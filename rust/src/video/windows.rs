//! Clip frames through Media Foundation: reads what the system player reads (MP4, MOV, WebM if the
//! codec is installed). The graphics card decodes and scales down; if it cannot, the processor
//! does.

use windows::Win32::Foundation::HMODULE;
use windows::Win32::Graphics::Direct3D::D3D_DRIVER_TYPE_HARDWARE;
use windows::Win32::Graphics::Direct3D11::{
    D3D11_CREATE_DEVICE_BGRA_SUPPORT, D3D11_CREATE_DEVICE_VIDEO_SUPPORT, D3D11_SDK_VERSION,
    D3D11CreateDevice, ID3D11Multithread,
};
use windows::Win32::Media::MediaFoundation::{
    IMFDXGIDeviceManager, IMFMediaType, IMFSample, IMFSourceReader, MF_MT_AUDIO_BITS_PER_SAMPLE,
    MF_MT_AUDIO_NUM_CHANNELS, MF_MT_AUDIO_SAMPLES_PER_SECOND, MF_MT_DEFAULT_STRIDE,
    MF_MT_FRAME_SIZE, MF_MT_MAJOR_TYPE, MF_MT_SUBTYPE, MF_PD_DURATION,
    MF_READWRITE_ENABLE_HARDWARE_TRANSFORMS, MF_SOURCE_READER_ALL_STREAMS,
    MF_SOURCE_READER_D3D_MANAGER, MF_SOURCE_READER_ENABLE_ADVANCED_VIDEO_PROCESSING,
    MF_SOURCE_READER_FIRST_AUDIO_STREAM, MF_SOURCE_READER_FIRST_VIDEO_STREAM,
    MF_SOURCE_READER_MEDIASOURCE, MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED,
    MF_SOURCE_READERF_ENDOFSTREAM, MF_VERSION, MFAudioFormat_AAC, MFAudioFormat_PCM,
    MFCreateAttributes, MFCreateDXGIDeviceManager, MFCreateMediaType, MFCreateSinkWriterFromURL,
    MFCreateSourceReaderFromURL, MFMediaType_Audio, MFMediaType_Video, MFSTARTUP_LITE, MFStartup,
    MFVideoFormat_RGB32,
};
use windows::Win32::System::Com::StructuredStorage::{PROPVARIANT, PropVariantToInt64};
use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx};
use windows::core::{Error, GUID, HSTRING, Interface, Result};

use super::ahead::Source;
use super::{Frame, Info};
use crate::record::{RATE, SoundFile};

const VIDEO: u32 = MF_SOURCE_READER_FIRST_VIDEO_STREAM.0 as u32;
/// Media Foundation time units (100 ns) in a millisecond.
const TICKS: i64 = 10_000;

pub struct Reader {
    reader: IMFSourceReader,
    info: Info,
    /// Bytes per row; negative means rows from bottom to top.
    stride: i32,
    /// The frame read for checking when opening.
    first: Option<Frame>,
}

/// Graphics card for Media Foundation; `None` if its driver cannot handle video.
fn video_card() -> Option<IMFDXGIDeviceManager> {
    // SAFETY: creates our own device; output values are our own variables.
    unsafe {
        let mut device = None;
        D3D11CreateDevice(
            None,
            D3D_DRIVER_TYPE_HARDWARE,
            HMODULE::default(),
            D3D11_CREATE_DEVICE_BGRA_SUPPORT | D3D11_CREATE_DEVICE_VIDEO_SUPPORT,
            None,
            D3D11_SDK_VERSION,
            Some(&mut device),
            None,
            None,
        )
        .ok()?;
        let device = device?;
        // The decoder works with the device from its own threads.
        let _ = device
            .cast::<ID3D11Multithread>()
            .ok()?
            .SetMultithreadProtected(true);
        let (mut token, mut manager) = (0, None);
        MFCreateDXGIDeviceManager(&mut token, &mut manager).ok()?;
        let manager = manager?;
        manager.ResetDevice(&device, token).ok()?;
        Some(manager)
    }
}

fn size(t: &IMFMediaType) -> Result<(u32, u32)> {
    // SAFETY: reads an attribute of a live type.
    let v = unsafe { t.GetUINT64(&MF_MT_FRAME_SIZE)? };
    Ok(((v >> 32) as u32, v as u32))
}

impl Reader {
    pub fn open(path: &str, max_width: u32, max_height: u32) -> Option<Self> {
        // SAFETY: starts COM and Media Foundation in our own thread.
        unsafe {
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            MFStartup(MF_VERSION, MFSTARTUP_LITE).ok()?;
        }
        // The first frame shows whether the graphics card can handle this clip.
        video_card()
            .and_then(|card| Self::try_open(path, max_width, max_height, Some(&card)).ok())
            .or_else(|| Self::try_open(path, max_width, max_height, None).ok())
    }

    fn try_open(
        path: &str,
        max_width: u32,
        max_height: u32,
        card: Option<&IMFDXGIDeviceManager>,
    ) -> Result<Self> {
        // SAFETY: an ordinary Media Foundation sequence; all objects live while used.
        unsafe {
            let mut attributes = None;
            MFCreateAttributes(&mut attributes, 3)?;
            if let Some(a) = &attributes {
                a.SetUINT32(&MF_SOURCE_READER_ENABLE_ADVANCED_VIDEO_PROCESSING, 1)?;
                if let Some(card) = card {
                    a.SetUnknown(&MF_SOURCE_READER_D3D_MANAGER, card)?;
                    a.SetUINT32(&MF_READWRITE_ENABLE_HARDWARE_TRANSFORMS, 1)?;
                }
            }
            let reader = MFCreateSourceReaderFromURL(&HSTRING::from(path), attributes.as_ref())?;
            reader.SetStreamSelection(MF_SOURCE_READER_ALL_STREAMS.0 as u32, false)?;
            reader.SetStreamSelection(VIDEO, true)?;
            let (w, h) = size(&reader.GetNativeMediaType(VIDEO, 0)?)?;
            let k = (f64::from(max_width) / f64::from(w.max(1)))
                .min(f64::from(max_height) / f64::from(h.max(1)))
                .min(1.0);
            // The sides are even: codecs require it.
            let fit = |n: u32| ((f64::from(n) * k) as u32 / 2 * 2).max(2);
            let set = |w: u32, h: u32| -> Result<()> {
                let t = MFCreateMediaType()?;
                t.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Video)?;
                t.SetGUID(&MF_MT_SUBTYPE, &MFVideoFormat_RGB32)?;
                t.SetUINT64(&MF_MT_FRAME_SIZE, u64::from(w) << 32 | u64::from(h))?;
                reader.SetCurrentMediaType(VIDEO, None, &t)
            };
            // Cannot scale down: use the native size.
            if set(fit(w), fit(h)).is_err() {
                let t = MFCreateMediaType()?;
                t.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Video)?;
                t.SetGUID(&MF_MT_SUBTYPE, &MFVideoFormat_RGB32)?;
                reader.SetCurrentMediaType(VIDEO, None, &t)?;
            }
            let duration = reader
                .GetPresentationAttribute(MF_SOURCE_READER_MEDIASOURCE.0 as u32, &MF_PD_DURATION)
                .and_then(|v| PropVariantToInt64(&v))
                .unwrap_or(0);
            let mut out = Self {
                reader,
                info: Info {
                    width: 0,
                    height: 0,
                    duration_ms: duration / TICKS,
                },
                stride: 0,
                first: None,
            };
            out.read_format()?;
            out.first = Some(out.read(0).ok_or_else(Error::empty)?);
            Ok(out)
        }
    }

    fn read_format(&mut self) -> Result<()> {
        // SAFETY: reads the current type of a live reader.
        unsafe {
            let t = self.reader.GetCurrentMediaType(VIDEO)?;
            (self.info.width, self.info.height) = size(&t)?;
            self.stride = t
                .GetUINT32(&MF_MT_DEFAULT_STRIDE)
                .map_or(self.info.width as i32 * 4, |s| s as i32);
        }
        Ok(())
    }

    fn read(&mut self, from_ms: i64) -> Option<Frame> {
        // There are few empty answers in a row: waiting must have a limit.
        for _ in 0..600 {
            let (mut flags, mut ts, mut sample) = (0u32, 0i64, None);
            // SAFETY: output values are our own variables.
            unsafe {
                self.reader
                    .ReadSample(
                        VIDEO,
                        0,
                        None,
                        Some(&mut flags),
                        Some(&mut ts),
                        Some(&mut sample),
                    )
                    .ok()?;
            }
            if flags & MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED.0 as u32 != 0 {
                self.read_format().ok()?;
            }
            if let Some(s) = sample
                && ts / TICKS >= from_ms
            {
                // SAFETY: the buffer is held (`Lock`) while copying; the length comes from the
                // system.
                let bgra = unsafe {
                    let buffer = s.ConvertToContiguousBuffer().ok()?;
                    let (mut data, mut len) = (std::ptr::null_mut(), 0u32);
                    buffer.Lock(&mut data, None, Some(&mut len)).ok()?;
                    let bytes = std::slice::from_raw_parts(data, len as usize);
                    let out = self.convert(bytes);
                    let _ = buffer.Unlock();
                    out
                }?;
                return Some(Frame {
                    width: self.info.width,
                    height: self.info.height,
                    ts: ts / TICKS,
                    bgra,
                });
            }
            if flags & MF_SOURCE_READERF_ENDOFSTREAM.0 as u32 != 0 {
                return None;
            }
        }
        None
    }

    /// BGRX with its own row stride → packed BGRA.
    fn convert(&self, data: &[u8]) -> Option<Vec<u8>> {
        let (w, h) = (self.info.width as usize, self.info.height as usize);
        let stride = self.stride.unsigned_abs() as usize;
        let mut out = vec![0; w * h * 4];
        for (y, to) in out.chunks_exact_mut(w * 4).enumerate() {
            let row = if self.stride < 0 { h - 1 - y } else { y };
            to.copy_from_slice(data.get(row * stride..)?.get(..w * 4)?);
            // The system does not fill in opacity.
            for p in to.as_chunks_mut::<4>().0 {
                p[3] = 0xFF;
            }
        }
        Some(out)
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
        // SAFETY: the default time format is a zero GUID, 100 ns.
        unsafe {
            let _ = self
                .reader
                .SetCurrentPosition(&GUID::zeroed(), &PROPVARIANT::from(ms.max(0) * TICKS));
        }
    }
}

// --- Sound ---

const AUDIO: u32 = MF_SOURCE_READER_FIRST_AUDIO_STREAM.0 as u32;

/// Writes the sound of the clip `path` to `to`.
pub fn sound(to: &str, path: &str) -> bool {
    // SAFETY: starts COM and Media Foundation in our own thread.
    unsafe {
        let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
        if MFStartup(MF_VERSION, MFSTARTUP_LITE).is_err() {
            return false;
        }
    }
    let Ok(reader) = open_sound(path) else {
        return false;
    };
    copy_aac(&reader, to).is_ok()
        || open_sound(path).is_ok_and(|reader| encode_aac(&reader, to).is_ok())
}

fn open_sound(path: &str) -> Result<IMFSourceReader> {
    // SAFETY: an ordinary Media Foundation sequence.
    unsafe {
        let reader = MFCreateSourceReaderFromURL(&HSTRING::from(path), None)?;
        reader.SetStreamSelection(MF_SOURCE_READER_ALL_STREAMS.0 as u32, false)?;
        reader.SetStreamSelection(AUDIO, true)?;
        Ok(reader)
    }
}

/// Every piece of sound up to the end of the clip.
fn each_sample(
    reader: &IMFSourceReader,
    mut take: impl FnMut(IMFSample) -> Result<()>,
) -> Result<()> {
    loop {
        let (mut flags, mut sample) = (0u32, None);
        // SAFETY: output values are our own variables.
        unsafe {
            reader.ReadSample(AUDIO, 0, None, Some(&mut flags), None, Some(&mut sample))?;
        }
        if let Some(s) = sample {
            take(s)?;
        }
        if flags & MF_SOURCE_READERF_ENDOFSTREAM.0 as u32 != 0 {
            return Ok(());
        }
    }
}

/// AAC goes to the new file as it is: quick and without loss.
fn copy_aac(reader: &IMFSourceReader, to: &str) -> Result<()> {
    // SAFETY: an ordinary Media Foundation sequence; all objects live while used.
    unsafe {
        let native = reader.GetNativeMediaType(AUDIO, 0)?;
        if native.GetGUID(&MF_MT_SUBTYPE)? != MFAudioFormat_AAC {
            return Err(Error::empty());
        }
        reader.SetCurrentMediaType(AUDIO, None, &native)?;
        let writer = MFCreateSinkWriterFromURL(&HSTRING::from(to), None, None)?;
        let stream = writer.AddStream(&native)?;
        writer.SetInputMediaType(stream, &native, None)?;
        writer.BeginWriting()?;
        each_sample(reader, |s| writer.WriteSample(stream, &s))?;
        writer.Finalize()
    }
}

/// Any other sound is decoded and compressed again.
fn encode_aac(reader: &IMFSourceReader, to: &str) -> std::result::Result<(), String> {
    let e = |e: Error| e.to_string();
    // SAFETY: see above; the buffer is held (`Lock`) while copying.
    unsafe {
        let pcm = MFCreateMediaType().map_err(e)?;
        pcm.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Audio)
            .map_err(e)?;
        pcm.SetGUID(&MF_MT_SUBTYPE, &MFAudioFormat_PCM).map_err(e)?;
        for (key, value) in [
            (&MF_MT_AUDIO_BITS_PER_SAMPLE, 16),
            (&MF_MT_AUDIO_SAMPLES_PER_SECOND, RATE),
            (&MF_MT_AUDIO_NUM_CHANNELS, 2),
        ] {
            pcm.SetUINT32(key, value).map_err(e)?;
        }
        reader.SetCurrentMediaType(AUDIO, None, &pcm).map_err(e)?;
        let mut file = SoundFile::create(to)?;
        let mut failed = None;
        each_sample(reader, |s| {
            let buffer = s.ConvertToContiguousBuffer()?;
            let (mut data, mut len) = (std::ptr::null_mut(), 0u32);
            buffer.Lock(&mut data, None, Some(&mut len))?;
            let bytes = std::slice::from_raw_parts(data, len as usize);
            if let Err(text) = file.write(bytes) {
                failed.get_or_insert(text);
            }
            buffer.Unlock()
        })
        .map_err(e)?;
        failed.map_or(Ok(()), Err)?;
        file.finish()
    }
}

#[cfg(test)]
mod tests {
    use windows_capture::encoder::{
        AudioSettingsBuilder, ContainerSettingsBuilder, VideoEncoder, VideoSettingsBuilder,
        VideoSettingsSubType,
    };

    use super::*;

    /// A clip of three seconds, as the app itself records streams.
    fn clip(path: &str) {
        let video = VideoSettingsBuilder::new(320, 240)
            .sub_type(VideoSettingsSubType::H264)
            .bitrate(500_000)
            .frame_rate(30);
        let audio = AudioSettingsBuilder::new()
            .sample_rate(RATE)
            .channel_count(2)
            .bit_per_sample(16)
            .bitrate(160_000);
        let mut e = VideoEncoder::new(video, audio, ContainerSettingsBuilder::new(), path)
            .expect("encoder");
        for i in 0..90u32 {
            e.send_frame_buffer(&vec![(i * 2) as u8; 320 * 240 * 4], i64::from(i) * 333_333)
                .expect("frame");
            let tone: Vec<u8> = (0..RATE / 30)
                .flat_map(|n| {
                    let v = ((n as f32 * 0.06).sin() * 8000.0) as i16;
                    [v.to_le_bytes(), v.to_le_bytes()].concat()
                })
                .collect();
            e.send_audio_buffer(&tone, 0).expect("sound");
        }
        e.finish().expect("file");
    }

    #[test]
    fn clip_is_read_to_the_end_and_its_sound_is_taken_out() {
        let dir = std::env::temp_dir().join("koksha-video-test");
        std::fs::create_dir_all(&dir).expect("folder");
        let at = |n: &str| dir.join(n).to_string_lossy().into_owned();
        let path = at("clip.mp4");
        clip(&path);
        let mut r = Reader::open(&path, 320, 240).expect("clip");
        assert!(r.info.duration_ms > 2500, "{:?}", r.info);
        let mut frames = 0;
        let mut last = -1;
        while let Some(f) = Source::next(&mut r, 0) {
            assert!(f.ts > last);
            last = f.ts;
            frames += 1;
        }
        assert!(frames > 80, "{frames} frames, the last at {last} ms");
        r.seek(1000);
        assert!(Source::next(&mut r, 1000).is_some());

        for (name, copy) in [("copy.m4a", true), ("again.m4a", false)] {
            let to = at(name);
            let reader = open_sound(&path).expect("sound");
            if copy {
                copy_aac(&reader, &to).expect("copy");
            } else {
                encode_aac(&reader, &to).expect("encode");
            }
            // SAFETY: asks a live reader.
            let length = unsafe {
                let r = open_sound(&to).expect("sound file");
                r.GetPresentationAttribute(MF_SOURCE_READER_MEDIASOURCE.0 as u32, &MF_PD_DURATION)
                    .and_then(|v| PropVariantToInt64(&v))
                    .expect("duration")
                    / TICKS
            };
            assert!((2500..3500).contains(&length), "{name}: {length} ms");
        }
    }
}
