//! Clip frames through the codecs of Android: reads what the system player reads. The codec draws
//! into an image reader, which gives the picture in a form that is the same on all phones.

use std::ffi::{CStr, c_void};
use std::fs::File;
use std::os::fd::AsRawFd;
use std::ptr::{null, null_mut};
use std::sync::mpsc::{self, Receiver, Sender};
use std::time::{Duration, Instant};

use ndk_sys::*;

use super::ahead::Source;
use super::{Frame, Info, scale, yuv};

/// A codec that is silent for so long has broken.
const PATIENCE: Duration = Duration::from_secs(2);
const OK: media_status_t = media_status_t::AMEDIA_OK;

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

unsafe fn free_images(p: *mut AImageReader) {
    // SAFETY: see `Owned`; nobody calls the listener afterwards.
    unsafe {
        AImageReader_setImageListener(p, null_mut());
        AImageReader_delete(p);
    }
}

unsafe fn free_image(p: *mut AImage) {
    // SAFETY: see `Owned`.
    unsafe { AImage_delete(p) };
}

unsafe extern "C" fn image_came(context: *mut c_void, _: *mut AImageReader) {
    // SAFETY: the sender lives longer than the image reader that calls.
    let _ = unsafe { &*context.cast::<Sender<()>>() }.send(());
}

/// Fields are freed in this order: the codec draws into the images, they call the sender.
pub struct Reader {
    codec: Owned<AMediaCodec>,
    images: Owned<AImageReader>,
    _came: Box<Sender<()>>,
    drawn: Receiver<()>,
    clip: Owned<AMediaExtractor>,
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
        let file = File::open(path).ok()?;
        let length = i64::try_from(file.metadata().ok()?.len()).ok()?;
        // SAFETY: an ordinary sequence of the system; all objects live while used, the file while it
        // is being opened (the system keeps its own handle).
        unsafe {
            let clip = Owned::new(AMediaExtractor_new(), free_extractor)?;
            if AMediaExtractor_setDataSourceFd(clip.0, file.as_raw_fd(), 0, length) != OK {
                return None;
            }
            let (track, format, mime) =
                (0..AMediaExtractor_getTrackCount(clip.0)).find_map(|i| {
                    let format =
                        Owned::new(AMediaExtractor_getTrackFormat(clip.0, i), free_format)?;
                    let mut mime = null();
                    let known = AMediaFormat_getString(format.0, AMEDIAFORMAT_KEY_MIME, &mut mime);
                    let mime = (known && !mime.is_null()).then(|| CStr::from_ptr(mime))?;
                    let video = mime.to_bytes().starts_with(b"video/");
                    video.then(|| (i, format, mime.to_owned()))
                })?;
            let side = |key| {
                let mut v = 0;
                (AMediaFormat_getInt32(format.0, key, &mut v) && v > 0).then_some(v)
            };
            let (width, height) = (
                side(AMEDIAFORMAT_KEY_WIDTH)?,
                side(AMEDIAFORMAT_KEY_HEIGHT)?,
            );
            let mut duration = 0;
            AMediaFormat_getInt64(format.0, AMEDIAFORMAT_KEY_DURATION, &mut duration);

            let mut images = null_mut();
            let kind = AIMAGE_FORMATS::AIMAGE_FORMAT_YUV_420_888.0 as i32;
            AImageReader_new(width, height, kind, 2, &mut images);
            let images = Owned::new(images, free_images)?;
            let (came, drawn) = mpsc::channel();
            let came = Box::new(came);
            let mut listener = AImageReader_ImageListener {
                context: (&raw const *came).cast_mut().cast(),
                onImageAvailable: Some(image_came),
            };
            let mut window = null_mut();
            if AImageReader_setImageListener(images.0, &mut listener) != OK
                || AImageReader_getWindow(images.0, &mut window) != OK
            {
                return None;
            }
            let codec = Owned::new(AMediaCodec_createDecoderByType(mime.as_ptr()), free_codec)?;
            if AMediaExtractor_selectTrack(clip.0, track) != OK
                || AMediaCodec_configure(codec.0, format.0, window, null_mut(), 0) != OK
                || AMediaCodec_start(codec.0) != OK
            {
                return None;
            }
            let mut out = Self {
                codec,
                images,
                _came: came,
                drawn,
                clip,
                max: (max_width, max_height),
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
            let first = out.read(0)?;
            (out.info.width, out.info.height) = (first.width, first.height);
            out.first = Some(first);
            Some(out)
        }
    }

    /// Gives the codec the next piece of the clip if it has room.
    fn feed(&mut self) -> Option<()> {
        // SAFETY: the buffer belongs to us until it is given back; the system tells its length.
        unsafe {
            let Ok(i) = usize::try_from(AMediaCodec_dequeueInputBuffer(self.codec.0, 0)) else {
                return Some(());
            };
            let mut room = 0;
            let buffer = AMediaCodec_getInputBuffer(self.codec.0, i, &mut room);
            if buffer.is_null() {
                return None;
            }
            let read = AMediaExtractor_readSampleData(self.clip.0, buffer, room);
            self.fed = read < 0;
            let (size, time, flags) = match usize::try_from(read) {
                Ok(size) => (size, AMediaExtractor_getSampleTime(self.clip.0).max(0), 0),
                Err(_) => (0, 0, AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM),
            };
            let sent = AMediaCodec_queueInputBuffer(self.codec.0, i, 0, size, time as u64, flags);
            AMediaExtractor_advance(self.clip.0);
            (sent == OK).then_some(())
        }
    }

    fn read(&mut self, from_ms: i64) -> Option<Frame> {
        let mut heard = Instant::now();
        while !self.ended && heard.elapsed() < PATIENCE {
            if !self.fed {
                self.feed()?;
            }
            // SAFETY: `info` is our own; the buffer is given back at once, drawn or not.
            unsafe {
                let mut info = std::mem::zeroed::<AMediaCodecBufferInfo>();
                let at = AMediaCodec_dequeueOutputBuffer(self.codec.0, &mut info, 5000);
                // Nothing yet, or the codec tells what its pictures are like.
                let Ok(i) = usize::try_from(at) else {
                    continue;
                };
                heard = Instant::now();
                self.ended = info.flags & AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM != 0;
                let ms = info.presentationTimeUs / 1000;
                let wanted = info.size > 0 && ms >= from_ms;
                if AMediaCodec_releaseOutputBuffer(self.codec.0, i, wanted) != OK {
                    return None;
                }
                if wanted {
                    return self.picture(info.presentationTimeUs);
                }
            }
        }
        None
    }

    /// The picture that the codec has just been told to draw.
    fn picture(&mut self, time_us: i64) -> Option<Frame> {
        let image = loop {
            self.drawn.recv_timeout(PATIENCE).ok()?;
            let (mut image, mut ns) = (null_mut(), 0);
            // SAFETY: output values are our own variables.
            unsafe {
                AImageReader_acquireNextImage(self.images.0, &mut image);
                let image = Owned::new(image, free_image)?;
                AImage_getTimestamp(image.0, &mut ns);
                // One that came too late the last time is passed over.
                if ns / 1000 == time_us {
                    break image;
                }
            }
        };
        let plane = |n| {
            let (mut data, mut length, mut row, mut step) = (null_mut(), 0, 0, 0);
            // SAFETY: the planes live as long as the image; the system tells their length.
            unsafe {
                let known = AImage_getPlaneData(image.0, n, &mut data, &mut length) == OK
                    && AImage_getPlaneRowStride(image.0, n, &mut row) == OK
                    && AImage_getPlanePixelStride(image.0, n, &mut step) == OK;
                if !known || data.is_null() {
                    return None;
                }
                Some(yuv::Plane {
                    data: std::slice::from_raw_parts(data, usize::try_from(length).ok()?),
                    row: usize::try_from(row).ok()?,
                    step: usize::try_from(step).ok()?,
                })
            }
        };
        // SAFETY: zeros are a valid value, the system fills it in.
        let part = unsafe {
            let mut part = std::mem::zeroed::<AImageCropRect>();
            (AImage_getCropRect(image.0, &mut part) == OK).then_some(part)?
        };
        let side = |from: i32, to: i32| usize::try_from(to - from).ok().filter(|n| *n > 0);
        let size = (side(part.left, part.right)?, side(part.top, part.bottom)?);
        let corner = (side(-1, part.left)? - 1, side(-1, part.top)? - 1);
        let bgra = yuv::bgra(&[plane(0)?, plane(1)?, plane(2)?], corner, size)?;
        let (bgra, (width, height)) = self.fit(bgra, size);
        Some(Frame {
            width: width as u32,
            height: height as u32,
            ts: time_us / 1000,
            bgra,
        })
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
        self.first
            .take()
            .filter(|f| f.ts >= from_ms)
            .or_else(|| self.read(from_ms))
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
