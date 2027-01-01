//! Recording on Windows. A conversation: everything the app itself plays (process loopback of our
//! process) and the microphone, to M4A. A stream: frames of the video track straight from WebRTC
//! ([`crate::plugin`]), its sound and the microphone, to MP4 (H.264 + AAC, Media Foundation).
//!
//! The microphone is the one of the call, after all processing ([`crate::mic::tap`]).

use std::collections::VecDeque;
use std::ffi::c_void;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use wasapi::{
    AudioClient, AudioClientProperties, DeviceEnumerator, Direction, Role, SampleType,
    StreamCategory, StreamMode, WaveFormat,
};
use windows::Win32::Media::MediaFoundation::{
    IMFSinkWriter, MF_MT_AUDIO_AVG_BYTES_PER_SECOND, MF_MT_AUDIO_BITS_PER_SAMPLE,
    MF_MT_AUDIO_BLOCK_ALIGNMENT, MF_MT_AUDIO_NUM_CHANNELS, MF_MT_AUDIO_SAMPLES_PER_SECOND,
    MF_MT_MAJOR_TYPE, MF_MT_SUBTYPE, MF_VERSION, MFAudioFormat_AAC, MFAudioFormat_PCM,
    MFCreateMediaType, MFCreateMemoryBuffer, MFCreateSample, MFCreateSinkWriterFromURL,
    MFMediaType_Audio, MFSTARTUP_LITE, MFStartup,
};
use windows::core::{GUID, HSTRING};
use windows_capture::encoder::{
    AudioSettingsBuilder, ContainerSettingsBuilder, VideoEncoder, VideoSettingsBuilder,
    VideoSettingsSubType,
};

use super::StreamSound;
use super::mix::{Clock, Queue, RATE, frames, to_pcm16};
use crate::plugin::{self, Ref, SoundTap};
use crate::sound::{Capture, Of};

/// Mixing rate of the sound.
const TICK: Duration = Duration::from_millis(20);
/// At most 30 frames a second.
const FRAME: Duration = Duration::from_millis(30);
/// How many frames wait for the encoder; if it cannot keep up, frames are skipped.
const FRAMES_WAITING: usize = 4;

type Shared = Arc<Mutex<Queue>>;
type Voices = Arc<Mutex<Vec<(String, Shared)>>>;

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

fn text(e: impl std::fmt::Display) -> String {
    e.to_string()
}

pub struct Recorder {
    stop: Arc<AtomicBool>,
    mic_on: Arc<AtomicBool>,
    /// Sound and, for a stream, frames too; the thread that writes the file must finish it.
    sources: Vec<JoinHandle<()>>,
    writer: Option<JoinHandle<Result<(), String>>>,
    taps: Vec<Tap>,
    /// Voices of the others in the recording of a stream, by the `id` of their track.
    voices: Voices,
    /// Where the microphone goes; removed together with the recording.
    _mic: Option<crate::mic::Tap>,
}

impl Recorder {
    pub fn call(path: &str, mic_on: bool) -> Result<Self, String> {
        let stop = Arc::new(AtomicBool::new(false));
        let mic_on = Arc::new(AtomicBool::new(mic_on));
        let app = Capture::start(Of::Us);
        let mic = Shared::default();
        // The file is opened here, to report an error at once.
        let mut file = SoundFile::create(path)?;
        let mut sources = Vec::new();
        let mic_tap = record_mic(&mic, &stop, &mut sources);
        let writer = std::thread::spawn({
            let (stop, mic_on) = (stop.clone(), mic_on.clone());
            move || {
                let _ = wasapi::initialize_mta();
                let mut clock = Clock::new();
                while !stop.load(Ordering::Relaxed) {
                    std::thread::sleep(TICK);
                    let mut samples = clock.due();
                    app.mix_into(&mut samples);
                    lock(&mic).mix_into(&mut samples, mic_on.load(Ordering::Relaxed));
                    file.write(&to_pcm16(&samples))?;
                }
                file.finish()
            }
        });
        Ok(Self {
            stop,
            mic_on,
            sources,
            writer: Some(writer),
            taps: Vec::new(),
            voices: Voices::default(),
            _mic: mic_tap,
        })
    }

    pub fn stream(
        path: &str,
        video: &str,
        sound: StreamSound,
        mic_on: bool,
    ) -> Result<Self, String> {
        let track = plugin::track(video).ok_or("stream not found")?;
        let stop = Arc::new(AtomicBool::new(false));
        let mic_on = Arc::new(AtomicBool::new(mic_on));
        let queue = Shared::default();
        let mic = Shared::default();
        let mut sources = Vec::new();
        let mut taps = Vec::new();
        let mut computer = None;
        match &sound {
            StreamSound::None => {}
            StreamSound::Track(id) => {
                // The stream sound may have ended: then the recording has no sound.
                if let Some(t) = plugin::track(id) {
                    taps.push(Tap::sound(t, queue.clone()));
                }
            }
            StreamSound::System => computer = Some(Capture::start(Of::Others)),
            StreamSound::Window(id) => computer = Of::window(id).map(Capture::start),
        }
        let (tx, rx) = std::sync::mpsc::sync_channel::<Picture>(FRAMES_WAITING);
        taps.push(Tap::video(track, tx));
        let mic_tap = record_mic(&mic, &stop, &mut sources);
        let voices = Voices::default();
        let writer = std::thread::spawn({
            let (stop, mic_on, voices) = (stop.clone(), mic_on.clone(), voices.clone());
            let path = path.to_owned();
            let sound = move |out: &mut [f32]| {
                lock(&queue).mix_into(out, true);
                if let Some(c) = &computer {
                    c.mix_into(out);
                }
                lock(&mic).mix_into(out, mic_on.load(Ordering::Relaxed));
                for (_, voice) in lock(&voices).iter() {
                    lock(voice).mix_into(out, true);
                }
            };
            move || write_video(&path, &rx, sound, &stop, &STREAM)
        });
        Ok(Self {
            stop,
            mic_on,
            sources,
            writer: Some(writer),
            taps,
            voices,
            _mic: mic_tap,
        })
    }

    /// A camera and a microphone. The microphone is taken from the system even in a call: there it may
    /// be off.
    pub fn message(path: &str, video: &str, microphone: &str) -> Result<Self, String> {
        let track = plugin::track(video).ok_or("camera not found")?;
        let stop = Arc::new(AtomicBool::new(false));
        let mic = Shared::default();
        let (tx, rx) = std::sync::mpsc::sync_channel::<Picture>(FRAMES_WAITING);
        let taps = vec![Tap::video(track, tx)];
        let sources = vec![listen(&mic, &stop, microphone)];
        let writer = std::thread::spawn({
            let (stop, path) = (stop.clone(), path.to_owned());
            let sound = move |out: &mut [f32]| lock(&mic).mix_into(out, true);
            move || write_video(&path, &rx, sound, &stop, &MESSAGE)
        });
        Ok(Self {
            stop,
            mic_on: Arc::default(),
            sources,
            writer: Some(writer),
            taps,
            voices: Voices::default(),
            _mic: None,
        })
    }

    pub fn set_mic(&self, on: bool) {
        self.mic_on.store(on, Ordering::Relaxed);
    }

    /// Whose voices are in the recording: `id` of their tracks.
    pub fn set_voices(&mut self, ids: &[String]) {
        lock(&self.voices).retain(|(id, _)| ids.contains(id));
        self.taps
            .retain(|t| t.voice.as_ref().is_none_or(|id| ids.contains(id)));
        for id in ids {
            if self.taps.iter().any(|t| t.voice.as_ref() == Some(id)) {
                continue;
            }
            if let Some(track) = plugin::track(id) {
                let queue = Shared::default();
                let mut tap = Tap::sound(track, queue.clone());
                tap.voice = Some(id.clone());
                self.taps.push(tap);
                lock(&self.voices).push((id.clone(), queue));
            }
        }
    }

    pub fn stop(mut self) -> Result<(), String> {
        // First unsubscribe from WebRTC: no frames come after that.
        self.taps.clear();
        self.stop.store(true, Ordering::Relaxed);
        for t in self.sources.drain(..) {
            let _ = t.join();
        }
        match self.writer.take() {
            Some(w) => w
                .join()
                .map_err(|_| "the recording was interrupted".to_owned())?,
            None => Ok(()),
        }
    }
}

impl Drop for Recorder {
    fn drop(&mut self) {
        self.stop.store(true, Ordering::Relaxed);
    }
}

// --- Sound file ---

/// M4A: AAC 128 kbit/s, 48 kHz, stereo.
pub(crate) struct SoundFile {
    writer: IMFSinkWriter,
    stream: u32,
    sent: u64,
}

// SAFETY: Media Foundation works in any thread with its own COM (MTA), and one thread always writes
// to the file.
unsafe impl Send for SoundFile {}

impl SoundFile {
    pub fn create(path: &str) -> Result<Self, String> {
        let _ = wasapi::initialize_mta();
        let audio = |subtype: &GUID, extra: &[(&GUID, u32)]| {
            // SAFETY: ordinary Media Foundation calls, all objects are ours.
            unsafe {
                let t = MFCreateMediaType()?;
                t.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Audio)?;
                t.SetGUID(&MF_MT_SUBTYPE, subtype)?;
                t.SetUINT32(&MF_MT_AUDIO_BITS_PER_SAMPLE, 16)?;
                t.SetUINT32(&MF_MT_AUDIO_SAMPLES_PER_SECOND, RATE)?;
                t.SetUINT32(&MF_MT_AUDIO_NUM_CHANNELS, 2)?;
                for (key, value) in extra {
                    t.SetUINT32(*key, *value)?;
                }
                windows::core::Result::Ok(t)
            }
        };
        // SAFETY: see above.
        unsafe {
            MFStartup(MF_VERSION, MFSTARTUP_LITE).map_err(text)?;
            let writer =
                MFCreateSinkWriterFromURL(&HSTRING::from(path), None, None).map_err(text)?;
            let aac = audio(
                &MFAudioFormat_AAC,
                &[(&MF_MT_AUDIO_AVG_BYTES_PER_SECOND, 16_000)],
            )
            .map_err(text)?;
            let pcm = audio(
                &MFAudioFormat_PCM,
                &[
                    (&MF_MT_AUDIO_BLOCK_ALIGNMENT, 4),
                    (&MF_MT_AUDIO_AVG_BYTES_PER_SECOND, RATE * 4),
                ],
            )
            .map_err(text)?;
            let stream = writer.AddStream(&aac).map_err(text)?;
            writer.SetInputMediaType(stream, &pcm, None).map_err(text)?;
            writer.BeginWriting().map_err(text)?;
            Ok(Self {
                writer,
                stream,
                sent: 0,
            })
        }
    }

    pub fn write(&mut self, pcm: &[u8]) -> Result<(), String> {
        /// The Media Foundation time unit is 100 ns.
        const SECOND: u64 = 10_000_000;
        if pcm.is_empty() {
            return Ok(());
        }
        let frames = pcm.len() as u64 / 4;
        // SAFETY: the buffer is allocated exactly for `pcm` and locked while copying.
        unsafe {
            let len = pcm.len() as u32;
            let buffer = MFCreateMemoryBuffer(len).map_err(text)?;
            let mut data = std::ptr::null_mut();
            buffer.Lock(&mut data, None, None).map_err(text)?;
            std::ptr::copy_nonoverlapping(pcm.as_ptr(), data, pcm.len());
            buffer.Unlock().map_err(text)?;
            buffer.SetCurrentLength(len).map_err(text)?;
            let sample = MFCreateSample().map_err(text)?;
            sample.AddBuffer(&buffer).map_err(text)?;
            let at = |n: u64| (n * SECOND / u64::from(RATE)) as i64;
            sample.SetSampleTime(at(self.sent)).map_err(text)?;
            sample.SetSampleDuration(at(frames)).map_err(text)?;
            self.writer
                .WriteSample(self.stream, &sample)
                .map_err(text)?;
        }
        self.sent += frames;
        Ok(())
    }

    pub fn finish(self) -> Result<(), String> {
        // SAFETY: writing has begun, nothing more is written.
        unsafe { self.writer.Finalize().map_err(text) }
    }
}

// --- Video ---

/// A BGRA frame, rows from top to bottom.
struct Picture {
    width: usize,
    height: usize,
    data: Vec<u8>,
    at: Instant,
}

/// How a video is written.
struct Shape {
    /// The middle of the picture as a square of this size; `None`: as large as the first frame.
    square: Option<usize>,
    /// Bits a second of the picture and of the sound.
    rates: (u32, u32),
}

const STREAM: Shape = Shape {
    square: None,
    rates: (8_000_000, 160_000),
};
const MESSAGE: Shape = Shape {
    square: Some(400),
    rates: (1_200_000, 96_000),
};

/// Writes until stopped.
fn write_video(
    path: &str,
    frames: &std::sync::mpsc::Receiver<Picture>,
    sound: impl Fn(&mut [f32]),
    stop: &AtomicBool,
    shape: &Shape,
) -> Result<(), String> {
    let _ = wasapi::initialize_mta();
    let first = loop {
        match frames.recv_timeout(TICK) {
            Ok(f) => break f,
            Err(_) if stop.load(Ordering::Relaxed) => {
                return Err("not a single frame arrived".into());
            }
            Err(_) => {}
        }
    };
    // H.264 needs even sizes.
    let (width, height) = match shape.square {
        Some(side) => (side, side),
        None => (first.width.max(2) & !1, first.height.max(2) & !1),
    };
    let video = VideoSettingsBuilder::new(width as u32, height as u32)
        .sub_type(VideoSettingsSubType::H264)
        .bitrate(shape.rates.0)
        .frame_rate(30);
    let audio = AudioSettingsBuilder::new()
        .sample_rate(RATE)
        .channel_count(2)
        .bit_per_sample(16)
        .bitrate(shape.rates.1);
    let mut encoder =
        VideoEncoder::new(video, audio, ContainerSettingsBuilder::new(), path).map_err(text)?;
    let start = first.at;
    let mut clock = Clock::new();
    let mut next = Some(first);
    while !stop.load(Ordering::Relaxed) {
        if let Some(f) = next.take() {
            let at = f.at.saturating_duration_since(start).as_nanos() / 100;
            let picture = match shape.square {
                Some(side) => super::square::cut(&f.data, f.width, f.height, side),
                None => fit(&f, width, height),
            };
            encoder
                .send_frame_buffer(&picture, at as i64)
                .map_err(text)?;
        }
        next = frames.recv_timeout(TICK).ok();
        let mut samples = clock.due();
        if !samples.is_empty() {
            sound(&mut samples);
            encoder
                .send_audio_buffer(&to_pcm16(&samples), 0)
                .map_err(text)?;
        }
    }
    encoder.finish().map_err(text)
}

/// A frame into the file size: centred, the rest is black or cut off. Rows from bottom to top, as
/// the encoder expects.
fn fit(f: &Picture, width: usize, height: usize) -> Vec<u8> {
    let mut out = vec![0u8; width * height * 4];
    let (w, h) = (f.width.min(width), f.height.min(height));
    let (sx, sy) = ((f.width - w) / 2, (f.height - h) / 2);
    let (dx, dy) = ((width - w) / 2, (height - h) / 2);
    for row in 0..h {
        let from = ((sy + row) * f.width + sx) * 4;
        let to = ((height - 1 - dy - row) * width + dx) * 4;
        out[to..to + w * 4].copy_from_slice(&f.data[from..from + w * 4]);
    }
    out
}

// --- Subscribing to WebRTC tracks ---

/// `RTCVideoRenderer`: a method table and the channel where frames go.
#[repr(C)]
struct VideoSink {
    table: *const VideoTable,
    out: std::sync::mpsc::SyncSender<Picture>,
    last: Mutex<Option<Instant>>,
}

#[repr(C)]
struct VideoTable {
    destroy: unsafe extern "system" fn(*mut VideoSink, u32) -> *mut VideoSink,
    on_frame: unsafe extern "system" fn(*mut VideoSink, *mut *mut c_void),
}

static VIDEO_TABLE: VideoTable = VideoTable {
    destroy: plugin::keep,
    on_frame,
};

unsafe extern "system" fn on_frame(this: *mut VideoSink, frame: *mut *mut c_void) {
    type Size = unsafe extern "system" fn(*mut c_void) -> i32;
    type Convert = unsafe extern "system" fn(*mut c_void, i32, *mut u8, i32, i32, i32) -> i32;
    /// `RTCVideoFrame::Type::kARGB` is B, G, R, A in memory.
    const BGRA: i32 = 0;
    // SAFETY: by Visual C++ rules an object parameter is passed as a pointer to a copy and released
    // by the called function, `Ref` does that. Method numbers come from `rtc_video_frame.h`; `this`
    // lives until unsubscribing.
    unsafe {
        let Some(frame) = Ref::from_raw(*frame) else {
            return;
        };
        let sink = &*this;
        let now = Instant::now();
        {
            let mut last = lock(&sink.last);
            if last.is_some_and(|t| now - t < FRAME) {
                return;
            }
            *last = Some(now);
        }
        let f = frame.as_ptr();
        let (width, height) = (
            plugin::method::<Size>(f, 4)(f),
            plugin::method::<Size>(f, 5)(f),
        );
        if width <= 0 || height <= 0 {
            return;
        }
        let mut data = vec![0u8; width as usize * height as usize * 4];
        plugin::method::<Convert>(f, 13)(f, BGRA, data.as_mut_ptr(), width * 4, width, height);
        let _ = sink.out.try_send(Picture {
            width: width as usize,
            height: height as usize,
            data,
            at: now,
        });
    }
}

/// A track subscription: removed together with it.
struct Tap {
    _source: From,
    /// `id` of the track if it is somebody's voice.
    voice: Option<String>,
}

enum From {
    Video(#[expect(dead_code, reason = "removed together with the tap")] Frames),
    Sound(#[expect(dead_code, reason = "removed together with the tap")] SoundTap),
}

impl Tap {
    fn video(track: Ref, out: std::sync::mpsc::SyncSender<Picture>) -> Self {
        Self {
            _source: From::Video(Frames::new(track, out)),
            voice: None,
        }
    }

    fn sound(track: Ref, queue: Shared) -> Self {
        let into = move |pcm: &[i16], rate, channels| lock(&queue).push_pcm16(pcm, rate, channels);
        Self {
            _source: From::Sound(SoundTap::new(track, into)),
            voice: None,
        }
    }
}

/// Frames of a video track.
struct Frames {
    track: Ref,
    sink: *mut VideoSink,
}

// SAFETY: the receiver is protected by a mutex and a channel, its memory is freed only after
// unsubscribing.
unsafe impl Send for Frames {}

impl Frames {
    fn new(track: Ref, out: std::sync::mpsc::SyncSender<Picture>) -> Self {
        let sink = Box::into_raw(Box::new(VideoSink {
            table: &VIDEO_TABLE,
            out,
            last: Mutex::new(None),
        }));
        // SAFETY: the method number comes from `rtc_video_track.h`, the receiver lives until
        // unsubscribing.
        unsafe {
            plugin::method::<Attach>(track.as_ptr(), ADD_RENDERER)(track.as_ptr(), sink.cast());
        }
        Self { track, sink }
    }
}

impl Drop for Frames {
    fn drop(&mut self) {
        let track = self.track.as_ptr();
        // SAFETY: unsubscribing waits for the current call to end, nobody needs the receiver after
        // it.
        unsafe {
            plugin::method::<Attach>(track, REMOVE_RENDERER)(track, self.sink.cast());
            drop(Box::from_raw(self.sink));
        }
    }
}

/// Methods of `RTCVideoTrack`.
type Attach = unsafe extern "system" fn(*mut c_void, *mut c_void);
const ADD_RENDERER: usize = 8;
const REMOVE_RENDERER: usize = 9;

// --- Microphone ---

/// The microphone of the call into `queue`; if WebRTC does not give it, the system one.
fn record_mic(
    queue: &Shared,
    stop: &Arc<AtomicBool>,
    sources: &mut Vec<JoinHandle<()>>,
) -> Option<crate::mic::Tap> {
    let tap = crate::mic::tap(queue.clone());
    if tap.is_none() {
        sources.push(listen(queue, stop, ""));
    }
    tap
}

/// A microphone of the system into `queue` until stopped; `id` is empty for the usual one.
fn listen(queue: &Shared, stop: &Arc<AtomicBool>, id: &str) -> JoinHandle<()> {
    let (queue, stop, id) = (queue.clone(), stop.clone(), id.to_owned());
    std::thread::spawn(move || {
        // There is no microphone: silence takes its place in the recording.
        let _ = capture_mic(&queue, &stop, &id);
    })
}

fn capture_mic(queue: &Shared, stop: &AtomicBool, id: &str) -> Result<(), wasapi::WasapiError> {
    let _ = wasapi::initialize_mta();
    let format = WaveFormat::new(32, 32, SampleType::Float, RATE as usize, 2, None);
    let all = DeviceEnumerator::new()?;
    let chosen = (!id.is_empty()).then(|| all.get_device(id).ok()).flatten();
    let mut client = match chosen {
        Some(device) => device,
        None => all.get_default_device_for_role(Direction::Capture, Role::Communications)?,
    }
    .get_iaudioclient()?;
    // Communication mode: Windows can subtract from the microphone what the speakers play.
    let _ = client
        .set_properties(AudioClientProperties::new().set_category(StreamCategory::Communications));
    let mode = StreamMode::EventsShared {
        autoconvert: true,
        buffer_duration_hns: 0,
    };
    client.initialize_client(&format, Direction::Capture, mode, None)?;
    enable_aec(&client);
    let event = client.set_get_eventhandle()?;
    let capture = client.get_audiocaptureclient()?;
    client.start_stream()?;
    let mut bytes = VecDeque::<u8>::new();
    while !stop.load(Ordering::Relaxed) {
        if event.wait_for_event(100).is_err() {
            continue;
        }
        capture.read_from_device_to_deque(&mut bytes)?;
        lock(queue).push(frames(&mut bytes));
    }
    let _ = client.stop_stream();
    Ok(())
}

/// System echo cancellation (Windows 11, if the device can): without it the voices of others from
/// the speakers would be recorded twice.
fn enable_aec(client: &AudioClient) {
    let render = DeviceEnumerator::new()
        .and_then(|en| en.get_default_device(Direction::Render))
        .and_then(|d| d.get_id());
    if let (Ok(true), Ok(id)) = (client.is_aec_supported(), render)
        && let Ok(ctrl) = client.get_aec_control()
    {
        let _ = ctrl.set_echo_cancellation_render_endpoint(Some(id));
    }
}
