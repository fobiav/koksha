//! Microphone on Windows.
//!
//! Call processing: WebRTC has a place for custom processing at the very end
//! (`RTCAudioProcessing::SetCapturePostProcessing`), but the `flutter_webrtc` plugin does not
//! expose it to Dart, so the object is taken through [`crate::plugin`].
//!
//! The microphone test is a WASAPI stream of its own and does not disturb a call.

use std::collections::VecDeque;
use std::ffi::c_void;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use super::dsp::{Chain, voice_level};
use super::noise::{Learner, NOISE_POINTS};
use super::spectrum::{Analyzer, Spectrum};
use super::{AUTO_DB, TestOptions, auto_gain_db, settings};
use crate::plugin;
use crate::record::mix::Queue;
use wasapi::{
    AudioClient, Device, DeviceEnumerator, Direction, Role, SampleType, StreamMode, WaveFormat,
};

const RATE: u32 = 48_000;
/// Full scale of samples inside WebRTC.
const WEBRTC_FULL: f32 = 32_768.0;

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

// --- Call processing ---

/// `RTCAudioProcessing::CustomProcessing`: a table of virtual methods.
#[repr(C)]
struct ProcessingTable {
    initialize: unsafe extern "system" fn(*mut Processing, i32, i32),
    process: unsafe extern "system" fn(*mut Processing, i32, i32, i32, *mut f32),
    reset: unsafe extern "system" fn(*mut Processing, i32),
    release: unsafe extern "system" fn(*mut Processing),
    destroy: unsafe extern "system" fn(*mut Processing, u32) -> *mut Processing,
}

#[repr(C)]
struct Processing {
    table: *const ProcessingTable,
}

// SAFETY: inside is only a pointer to a constant static table.
unsafe impl Sync for Processing {}

static TABLE: ProcessingTable = ProcessingTable {
    initialize: on_initialize,
    process: on_process,
    reset: on_reset,
    release: on_release,
    destroy: on_destroy,
};

/// The object for WebRTC: lives as long as the app runs and has no data.
static PROCESSING: Processing = Processing { table: &TABLE };

static CHAIN: Mutex<Option<Chain>> = Mutex::new(None);

unsafe extern "system" fn on_initialize(_: *mut Processing, rate: i32, _channels: i32) {
    *lock(&CHAIN) = Some(Chain::new(rate.unsigned_abs(), auto_gain_db()));
}

unsafe extern "system" fn on_process(
    _: *mut Processing,
    _bands: i32,
    frames: i32,
    _size: i32,
    buffer: *mut f32,
) {
    let Ok(frames) = usize::try_from(frames) else {
        return;
    };
    if buffer.is_null() || frames == 0 {
        return;
    }
    // SAFETY: WebRTC passes the first channel, `frames` samples (10 ms), and does not touch them
    // until we return.
    let samples = unsafe { std::slice::from_raw_parts_mut(buffer, frames) };
    let now = *settings();
    let mut guard = lock(&CHAIN);
    let chain = guard.get_or_insert_with(|| Chain::new(samples.len() as u32 * 100, auto_gain_db()));
    chain.process(samples, WEBRTC_FULL, now);
    AUTO_DB.store(chain.auto_db().to_bits(), Ordering::Relaxed);
    drop(guard);
    for (_, queue) in lock(&TAPS).iter() {
        lock(queue).push_mono(samples, WEBRTC_FULL, samples.len() as u32 * 100);
    }
}

/// Recordings that take the microphone of the call as the others hear it.
static TAPS: Mutex<Vec<(u64, Arc<Mutex<Queue>>)>> = Mutex::new(Vec::new());
static NEXT_TAP: AtomicU64 = AtomicU64::new(0);

/// The microphone goes to a queue until this is dropped.
pub struct Tap(u64);

impl Drop for Tap {
    fn drop(&mut self) {
        lock(&TAPS).retain(|(id, _)| *id != self.0);
    }
}

/// Send the microphone of the call to `queue`. `None`: processing is not attached.
pub fn tap(queue: Arc<Mutex<Queue>>) -> Option<Tap> {
    if !ATTACHED.load(Ordering::Relaxed) {
        return None;
    }
    let id = NEXT_TAP.fetch_add(1, Ordering::Relaxed);
    lock(&TAPS).push((id, queue));
    Some(Tap(id))
}

/// Whether WebRTC calls [`PROCESSING`].
static ATTACHED: AtomicBool = AtomicBool::new(false);

unsafe extern "system" fn on_reset(_: *mut Processing, rate: i32) {
    *lock(&CHAIN) = Some(Chain::new(rate.unsigned_abs(), auto_gain_db()));
}

unsafe extern "system" fn on_release(_: *mut Processing) {}

unsafe extern "system" fn on_destroy(this: *mut Processing, _: u32) -> *mut Processing {
    this
}

/// Start processing anew (the microphone changed).
pub fn reset_chain() {
    *lock(&CHAIN) = None;
}

pub fn attach() -> bool {
    type SetPostProcessing = unsafe extern "system" fn(*mut c_void, *mut Processing);

    let Some(processing) = plugin::audio_processing() else {
        return false;
    };
    // SAFETY: the fourth method of `RTCAudioProcessing`; `PROCESSING` lives forever.
    unsafe {
        plugin::method::<SetPostProcessing>(processing.as_ptr(), 3)(
            processing.as_ptr(),
            (&raw const PROCESSING).cast_mut(),
        );
    }
    ATTACHED.store(true, Ordering::Relaxed);
    true
}

// --- Microphone test ---

struct Test {
    stop: Arc<AtomicBool>,
    thread: JoinHandle<()>,
}

static TEST: Mutex<Option<Test>> = Mutex::new(None);
static LISTEN: AtomicBool = AtomicBool::new(false);
/// The loudest sample since the last poll (`f32` as bits).
static PEAK: AtomicU32 = AtomicU32::new(0);
/// The noise sample being recorded.
static LEARNER: Mutex<Option<Learner>> = Mutex::new(None);
/// Volumes of the pieces of the voice being measured, dB.
static PIECES: Mutex<Option<Vec<f32>>> = Mutex::new(None);
/// The last sound before and after processing.
static ANALYZER: Mutex<Analyzer> = Mutex::new(Analyzer::new());

pub fn test_start(options: TestOptions) {
    test_stop();
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    let thread = std::thread::spawn(move || {
        // There is no microphone or no access to it: the meter stays at zero.
        let _ = run_test(&options, &flag);
    });
    *lock(&TEST) = Some(Test { stop, thread });
}

pub fn test_stop() {
    let test = lock(&TEST).take();
    if let Some(t) = test {
        t.stop.store(true, Ordering::Relaxed);
        let _ = t.thread.join();
    }
    LISTEN.store(false, Ordering::Relaxed);
    PEAK.store(0, Ordering::Relaxed);
    lock(&ANALYZER).clear();
}

pub fn learn_noise() -> Option<[f32; NOISE_POINTS]> {
    /// Longer than the sample takes: the test has stopped.
    const WAIT: Duration = Duration::from_secs(6);

    *lock(&LEARNER) = Some(Learner::new(RATE as f32));
    let start = Instant::now();
    while start.elapsed() < WAIT && !lock(&LEARNER).as_ref().is_none_or(Learner::done) {
        std::thread::sleep(Duration::from_millis(50));
    }
    let learner = lock(&LEARNER).take()?;
    if learner.done() {
        learner.sample()
    } else {
        None
    }
}

pub fn measure_voice(time: Duration) -> Option<f32> {
    *lock(&PIECES) = Some(Vec::new());
    std::thread::sleep(time);
    let pieces = lock(&PIECES).take()?;
    voice_level(&pieces)
}

pub fn test_listen(on: bool) {
    LISTEN.store(on, Ordering::Relaxed);
}

pub fn test_peak() -> f32 {
    f32::from_bits(PEAK.swap(0, Ordering::Relaxed))
}

pub fn test_spectrum() -> Spectrum {
    // The copy is made under the lock, the counting is not: the sound must not wait.
    let sound = lock(&ANALYZER).clone();
    sound.spectrum(RATE as f32)
}

/// The chosen device or, if missing, the default communication device.
fn device(id: &str, direction: Direction) -> Result<Device, wasapi::WasapiError> {
    let all = DeviceEnumerator::new()?;
    if !id.is_empty()
        && let Ok(d) = all.get_device(id)
    {
        return Ok(d);
    }
    all.get_default_device_for_role(direction, Role::Communications)
}

fn open(id: &str, direction: Direction) -> Result<AudioClient, wasapi::WasapiError> {
    let mut client = device(id, direction)?.get_iaudioclient()?;
    // Playback is stereo: a single channel would sound only in the left ear.
    let channels = match direction {
        Direction::Capture => 1,
        Direction::Render => 2,
    };
    let format = WaveFormat::new(32, 32, SampleType::Float, RATE as usize, channels, None);
    let mode = match direction {
        Direction::Capture => StreamMode::EventsShared {
            autoconvert: true,
            buffer_duration_hns: 0,
        },
        Direction::Render => StreamMode::PollingShared {
            autoconvert: true,
            buffer_duration_hns: 1_000_000,
        },
    };
    client.initialize_client(&format, direction, mode, None)?;
    Ok(client)
}

fn run_test(options: &TestOptions, stop: &AtomicBool) -> Result<(), wasapi::WasapiError> {
    /// Bytes in a stereo frame of playback.
    const FRAME: usize = 8;
    /// No more than this (bytes, 100 ms) is kept in the queue: otherwise the voice lags.
    const QUEUE_MAX: usize = RATE as usize / 10 * FRAME;

    let _ = wasapi::initialize_mta();
    let input = open(&options.microphone, Direction::Capture)?;
    let event = input.set_get_eventhandle()?;
    let capture = input.get_audiocaptureclient()?;
    // The level is seen even without headphones or speakers.
    let output = open(&options.speaker, Direction::Render)
        .and_then(|c| Ok((c.get_audiorenderclient()?, c)))
        .ok();
    input.start_stream()?;

    let mut chain = Chain::new(RATE, auto_gain_db());
    let mut bytes = VecDeque::<u8>::new();
    let mut samples = Vec::<f32>::new();
    let mut queue = VecDeque::<u8>::new();
    let mut playing = false;
    while !stop.load(Ordering::Relaxed) {
        if event.wait_for_event(100).is_err() {
            continue;
        }
        capture.read_from_device_to_deque(&mut bytes)?;
        samples.clear();
        while bytes.len() >= 4 {
            let b: Vec<u8> = bytes.drain(..4).collect();
            samples.push(f32::from_le_bytes([b[0], b[1], b[2], b[3]]));
        }
        let now = *settings();
        lock(&ANALYZER).before.push(&samples);
        if let Some(l) = lock(&LEARNER).as_mut() {
            l.push(&samples);
        }
        chain.process(&mut samples, 1.0, now);
        lock(&ANALYZER).after.push(&samples);
        if let Some(p) = lock(&PIECES).as_mut()
            && !samples.is_empty()
        {
            p.push(chain.level_db());
        }
        // Positive `f32` compare like their bits.
        PEAK.fetch_max(chain.peak().to_bits(), Ordering::Relaxed);

        let Some((render, client)) = &output else {
            continue;
        };
        let listen = LISTEN.load(Ordering::Relaxed);
        if listen != playing {
            queue.clear();
            if listen {
                client.start_stream()?;
            } else {
                client.stop_stream()?;
                client.reset_stream()?;
            }
            playing = listen;
        }
        if listen {
            queue.extend(
                samples
                    .iter()
                    .flat_map(|s| [*s, *s])
                    .flat_map(f32::to_le_bytes),
            );
            let extra = queue.len().saturating_sub(QUEUE_MAX);
            queue.drain(..extra);
            let free = client.get_available_space_in_frames()? as usize;
            render.write_to_device_from_deque(free.min(queue.len() / FRAME), &mut queue, None)?;
        }
    }
    let _ = input.stop_stream();
    if let Some((_, client)) = &output
        && playing
    {
        let _ = client.stop_stream();
    }
    Ok(())
}
