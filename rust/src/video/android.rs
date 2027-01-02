//! Clip frames through the codecs of Android: reads what the system player reads. The codec gives
//! the picture as bytes and tells how they lie (`image-data`), the same way on all phones.

use std::ffi::{CStr, c_void};
use std::fs::File;
use std::os::fd::AsRawFd;
use std::ptr::{null, null_mut};
use std::time::{Duration, Instant};

use ndk_sys::*;

use super::ahead::Source;
use super::{Frame, Info, scale, yuv};
use crate::journal;

/// A codec that is silent for so long has broken.
const PATIENCE: Duration = Duration::from_secs(2);
const OK: media_status_t = media_status_t::AMEDIA_OK;
/// Any 8-bit YUV 4:2:0, described by the codec: `COLOR_FormatYUV420Flexible`.
const FLEXIBLE_YUV: i32 = 0x7F42_0888;

/// What the system gave and what it takes back.
struct Owned<T>(*mut T, unsafe fn(*mut T));

impl<T> Owned<T> {
    fn new(p: *mut T, free: unsafe fn(*mut T)) -> Option<Self> {
        (!p.is_null()).then_some(Self(p, free))
    }
}

impl<T> Drop for Owned<T> {
    fn drop(&mut self) {
        // SAFETY: a live object of the system, freed once.
        unsafe { (self.1)(self.0) }
    }
}

unsafe fn free_extractor(p: *mut AMediaExtractor) {
    // SAFETY: see `Owned`.
    unsafe { AMediaExtractor_delete(p) };
}

unsafe fn free_format(p: *mut AMediaFormat) {
    // SAFETY: see `Owned`.
    unsafe { AMediaFormat_delete(p) };
}

unsafe fn free_codec(p: *mut AMediaCodec) {
    // SAFETY: see `Owned`.
    unsafe {
        AMediaCodec_stop(p);
        AMediaCodec_delete(p);
    }
}

fn done(status: media_status_t, what: &str) -> Result<(), String> {
    (status == OK)
        .then_some(())
        .ok_or_else(|| format!("{what} failed: {}", status.0))
}

pub struct Reader {
    codec: Owned<AMediaCodec>,
    clip: Owned<AMediaExtractor>,
    /// The seen part of a picture; the codec may add to its sides.
    size: (usize, usize),
    /// How the bytes of a picture lie; asked from the codec when needed.
    layout: Option<yuv::Layout>,
    max: (u32, u32),
    scale: Option<scale::Down>,
    info: Info,
    /// Everything was given to the codec.
    fed: bool,
    ended: bool,
    /// The frame read for checking when opening.
    first: Option<Frame>,
}

impl Reader {
    pub fn open(path: &str, max_width: u32, max_height: u32) -> Option<Self> {
        Self::try_open(path, (max_width, max_height))
            .inspect_err(|e| journal::add("Video", format!("a clip was not opened: {e}")))
            .ok()
    }

    fn try_open(path: &str, max: (u32, u32)) -> Result<Self, String> {
        let file = File::open(path).map_err(|e| format!("no file, {}", e.kind()))?;
        let length = file.metadata().map_err(|e| e.to_string())?.len();
        let size = i64::try_from(length).map_err(|e| e.to_string())?;
        // SAFETY: an ordinary sequence of the system; all objects live while used, the file while it
        // is being opened (the system keeps its own handle).
        unsafe {
            let clip = Owned::new(AMediaExtractor_new(), free_extractor).ok_or("no extractor")?;
            let set = AMediaExtractor_setDataSourceFd(clip.0, file.as_raw_fd(), 0, size);
            done(set, "the file").map_err(|e| format!("{e}, {length} bytes"))?;
            let tracks = AMediaExtractor_getTrackCount(clip.0);
            let (track, format, mime) = (0..tracks)
                .find_map(|i| {
                    let format =
                        Owned::new(AMediaExtractor_getTrackFormat(clip.0, i), free_format)?;
                    let mut mime = null();
                    let known = AMediaFormat_getString(format.0, AMEDIAFORMAT_KEY_MIME, &mut mime);
                    let mime = (known && !mime.is_null()).then(|| CStr::from_ptr(mime))?;
                    let video = mime.to_bytes().starts_with(b"video/");
                    video.then(|| (i, format, mime.to_owned()))
                })
                .ok_or_else(|| format!("no picture among {tracks} tracks, {length} bytes"))?;
            let side = |key| {
                let mut v = 0;
                let known = AMediaFormat_getInt32(format.0, key, &mut v);
                let side = usize::try_from(v).ok().filter(|v| known && *v > 0);
                side.ok_or("no size of the picture")
            };
            let size = (
                side(AMEDIAFORMAT_KEY_WIDTH)?,
                side(AMEDIAFORMAT_KEY_HEIGHT)?,
            );
            let mut duration = 0;
            AMediaFormat_getInt64(format.0, AMEDIAFORMAT_KEY_DURATION, &mut duration);

            AMediaFormat_setInt32(format.0, AMEDIAFORMAT_KEY_COLOR_FORMAT, FLEXIBLE_YUV);
            let codec = Owned::new(AMediaCodec_createDecoderByType(mime.as_ptr()), free_codec)
                .ok_or("no codec")?;
            done(
                AMediaExtractor_selectTrack(clip.0, track),
                "choosing the track",
            )?;
            done(
                AMediaCodec_configure(codec.0, format.0, null_mut(), null_mut(), 0),
                "setting the codec",
            )?;
            done(AMediaCodec_start(codec.0), "starting the codec")?;
            let mut out = Self {
                codec,
                clip,
                size,
                layout: None,
                max,
                scale: None,
                info: Info {
                    width: 0,
                    height: 0,
                    duration_ms: duration / 1000,
                },
                fed: false,
                ended: false,
                first: None,
            };
            let first = out.read(0)?.ok_or("no pictures in it")?;
            (out.info.width, out.info.height) = (first.width, first.height);
            out.first = Some(first);
            Ok(out)
        }
    }

    /// Gives the codec the next piece of the clip if it has room.
    fn feed(&mut self) -> Result<(), String> {
        // SAFETY: the buffer belongs to us until it is given back; the system tells its length.
        unsafe {
            let Ok(i) = usize::try_from(AMediaCodec_dequeueInputBuffer(self.codec.0, 0)) else {
                return Ok(());
            };
            let mut room = 0;
            let buffer = AMediaCodec_getInputBuffer(self.codec.0, i, &mut room);
            if buffer.is_null() {
                return Err("no room for a piece".into());
            }
            let read = AMediaExtractor_readSampleData(self.clip.0, buffer, room);
            self.fed = read < 0;
            let (size, time, flags) = match usize::try_from(read) {
                Ok(size) => (size, AMediaExtractor_getSampleTime(self.clip.0).max(0), 0),
                Err(_) => (0, 0, AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM),
            };
            let sent = AMediaCodec_queueInputBuffer(self.codec.0, i, 0, size, time as u64, flags);
            AMediaExtractor_advance(self.clip.0);
            done(sent, "giving a piece")
        }
    }

    /// The next picture not earlier than `from_ms`; `None` when the clip has ended.
    fn read(&mut self, from_ms: i64) -> Result<Option<Frame>, String> {
        let mut heard = Instant::now();
        while !self.ended {
            if heard.elapsed() > PATIENCE {
                return Err("the codec is silent".into());
            }
            if !self.fed {
                self.feed()?;
            }
            // SAFETY: `info` is our own; the buffer is given back after its bytes were copied.
            unsafe {
                let mut info = std::mem::zeroed::<AMediaCodecBufferInfo>();
                let at = AMediaCodec_dequeueOutputBuffer(self.codec.0, &mut info, 5000);
                if at == AMEDIACODEC_INFO_OUTPUT_FORMAT_CHANGED as isize {
                    self.layout = None;
                }
                // Nothing yet, or the pictures lie in another way from now on.
                let Ok(i) = usize::try_from(at) else {
                    continue;
                };
                heard = Instant::now();
                self.ended = info.flags & AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM != 0;
                let wanted = info.size > 0 && info.presentationTimeUs / 1000 >= from_ms;
                let picture = wanted.then(|| self.picture(i, info.offset));
                let back = AMediaCodec_releaseOutputBuffer(self.codec.0, i, false);
                done(back, "giving a picture back")?;
                if let Some(bgra) = picture {
                    let (bgra, (width, height)) = self.fit(bgra?, self.size);
                    return Ok(Some(Frame {
                        width: width as u32,
                        height: height as u32,
                        ts: info.presentationTimeUs / 1000,
                        bgra,
                    }));
                }
            }
        }
        Ok(None)
    }

    /// What the codec tells about its pictures.
    fn told(&self) -> Result<yuv::Layout, String> {
        // SAFETY: the description lives as long as the format, both are copied from.
        unsafe {
            let format = Owned::new(AMediaCodec_getOutputFormat(self.codec.0), free_format)
                .ok_or("the codec tells nothing")?;
            let (mut data, mut length) = (null_mut::<c_void>(), 0);
            let known =
                AMediaFormat_getBuffer(format.0, c"image-data".as_ptr(), &mut data, &mut length)
                    && !data.is_null();
            known
                .then(|| std::slice::from_raw_parts(data.cast::<u8>(), length))
                .and_then(yuv::Layout::read)
                .ok_or_else(|| {
                    let all = AMediaFormat_toString(format.0);
                    let all = (!all.is_null()).then(|| CStr::from_ptr(all).to_owned());
                    format!(
                        "unknown pictures: {}",
                        all.unwrap_or_default().to_string_lossy()
                    )
                })
        }
    }

    /// The picture in the buffer `i`, as large as it was made; `offset` is where its bytes begin.
    fn picture(&mut self, i: usize, offset: i32) -> Result<Vec<u8>, String> {
        let layout = match self.layout.take() {
            Some(layout) => layout,
            None => self.told()?,
        };
        let layout = self.layout.insert(layout);
        let offset = usize::try_from(offset).map_err(|e| e.to_string())?;
        let mut length = 0;
        // SAFETY: the buffer is ours until it is given back. The system tells the length of all of
        // it, and points at `offset` in it; the planes are counted from its beginning.
        let data = unsafe {
            let data = AMediaCodec_getOutputBuffer(self.codec.0, i, &mut length);
            if data.is_null() {
                return Err("no bytes of the picture".into());
            }
            std::slice::from_raw_parts(data.sub(offset), length)
        };
        layout
            .planes(data)
            .and_then(|planes| yuv::bgra(&planes, self.size))
            .ok_or_else(|| format!("{length} bytes are too few for {:?}, {layout:?}", self.size))
    }

    fn fit(&mut self, bgra: Vec<u8>, size: (usize, usize)) -> (Vec<u8>, (usize, usize)) {
        let (width, height) = (size.0 as f64, size.1 as f64);
        let k = (f64::from(self.max.0) / width).min(f64::from(self.max.1) / height);
        if k >= 1.0 {
            return (bgra, size);
        }
        let less = |n: f64| ((n * k).round() as usize).max(1);
        let to = (less(width), less(height));
        let scale = match self.scale.take() {
            Some(s) if s.from == size => s,
            _ => scale::Down::new(size, to),
        };
        (self.scale.insert(scale).run(&bgra), to)
    }
}

impl Source for Reader {
    fn info(&self) -> Info {
        self.info
    }

    fn next(&mut self, from_ms: i64) -> Option<Frame> {
        self.first.take().filter(|f| f.ts >= from_ms).or_else(|| {
            self.read(from_ms).unwrap_or_else(|e| {
                journal::add("Video", format!("a clip stopped: {e}"));
                None
            })
        })
    }

    fn seek(&mut self, ms: i64) {
        self.first = None;
        // SAFETY: both are alive and used from this thread alone.
        unsafe {
            let before = SeekMode::AMEDIAEXTRACTOR_SEEK_PREVIOUS_SYNC;
            AMediaExtractor_seekTo(self.clip.0, ms.max(0) * 1000, before);
            AMediaCodec_flush(self.codec.0);
        }
        (self.fed, self.ended) = (false, false);
    }
}
