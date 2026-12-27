//! Microphone on Windows.
//!
//! Call processing: WebRTC has a place for custom processing at the very end
//! (`RTCAudioProcessing::SetCapturePostProcessing`), but the `flutter_webrtc` plugin does not
//! expose it to Dart, so the object is taken through [`crate::plugin`].
//!
//! The microphone test is a WASAPI stream of its own and does not disturb a call.

use std::collections::VecDeque;
use std::ffi::c_void;
use std::sync::atomic::{AtomicBool, AtomicI32, AtomicU32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use super::dsp::{Chain, Meters, voice_level};
use super::fresh::{self, Live};
use super::noise::{Learner, NOISE_POINTS};
use super::spectrum::{Analyzer, Spectrum};
use super::{AUTO_DB, TestOptions, auto_gain_db, gain_for, sample, settings};
use crate::plugin;
use crate::record::mix::Queue;
use wasapi::{
    AudioClient, Device, DeviceEnumerator, Direction, Role, SampleType, StreamMode, WaveFormat,
};

const RATE: u32 = sample::RATE;
/// Bytes in a stereo frame of playback.
const STEREO: usize = 8;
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
/// The new processing of the call.
static LIVE: Mutex<Option<Live>> = Mutex::new(None);

/// `true`: the sound has been processed the new way or must stay as it is.
fn process_new(live: &mut Option<Live>, samples: &mut [f32], full: f32, rate: u32) -> bool {
    let wanted = fresh::settings();
    match wanted {
        Some(s) if !fresh::untouched(&s) => {
            if !live.as_ref().is_some_and(|l| l.fits(rate)) {
                // First the old one gives its networks back.
                *live = None;
                *live = Some(Live::new(rate, s));
            }
            if let Some(live) = live {
                live.process(samples, full, s);
            }
        }
        _ => *live = None,
    }
    wanted.is_some()
}

/// The call is over: what the processing has taken is given back.
pub fn rest() {
    *lock(&LIVE) = None;
    fresh::nets::free();
}

/// WebRTC starts anew whenever its own settings change; the sound goes on, so the state stays.
fn renew(rate: i32) {
    let rate = rate.unsigned_abs();
    let mut chain = lock(&CHAIN);
    if !chain.as_ref().is_some_and(|c| c.fits(rate)) {
        *chain = Some(Chain::new(rate, auto_gain_db()));
    }
}

/// Channels of the processed sound. There are two when something in the call is sent in stereo and
/// the echo canceller is off.
static CHANNELS: AtomicI32 = AtomicI32::new(1);

unsafe extern "system" fn on_initialize(_: *mut Processing, rate: i32, channels: i32) {
    CHANNELS.store(channels, Ordering::Relaxed);
    renew(rate);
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
    let rate = samples.len() as u32 * 100;
    if !process_new(&mut lock(&LIVE), samples, WEBRTC_FULL, rate) {
        let now = *settings();
        let mut guard = lock(&CHAIN);
        let chain = guard.get_or_insert_with(|| Chain::new(rate, auto_gain_db()));
        chain.process(samples, WEBRTC_FULL, now);
        AUTO_DB.store(chain.auto_db().to_bits(), Ordering::Relaxed);
    }
    let loudest = samples.iter().fold(0.0f32, |m, s| m.max(s.abs())) / WEBRTC_FULL;
    // Positive `f32` compare like their bits.
    CALL_PEAK.fetch_max(loudest.to_bits(), Ordering::Relaxed);
    for (_, queue) in lock(&TAPS).iter() {
        lock(queue).push_mono(samples, WEBRTC_FULL, samples.len() as u32 * 100);
    }
    if crate::stereo::feed(samples, WEBRTC_FULL) {
        samples.fill(0.0);
    }
    if CHANNELS.load(Ordering::Relaxed) == 2 {
        // SAFETY: the plugin gives only the first channel, but channels lie one after another in
        // one block (`ChannelBuffer` of WebRTC). Left as it is, the second one would carry the
        // unprocessed microphone past everything above.
        unsafe { std::ptr::copy_nonoverlapping(buffer, buffer.add(frames), frames) };
    }
}

/// The loudest sample sent to the call since the last poll (`f32` as bits).
static CALL_PEAK: AtomicU32 = AtomicU32::new(0);

pub fn call_level() -> Option<f32> {
    let peak = f32::from_bits(CALL_PEAK.swap(0, Ordering::Relaxed));
    ATTACHED.load(Ordering::Relaxed).then_some(peak)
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
    renew(rate);
}

unsafe extern "system" fn on_release(_: *mut Processing) {}

unsafe extern "system" fn on_destroy(this: *mut Processing, _: u32) -> *mut Processing {
    this
}

/// The gain for this microphone is known already.
pub fn set_auto_gain_db(db: f32) {
    if let Some(chain) = lock(&CHAIN).as_mut() {
        chain.set_auto_db(db);
    }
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
    // Another call: nothing of the last one stays.
    *lock(&CHAIN) = None;
    *lock(&LIVE) = None;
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
/// What the modules have been doing since the last poll.
static METERS: Mutex<Option<Meters>> = Mutex::new(None);
/// The noise sample being recorded.
static LEARNER: Mutex<Option<Learner>> = Mutex::new(None);
/// The voice being measured: volumes of its pieces, dB, and the untouched sound.
static VOICE: Mutex<Option<(Vec<f32>, Vec<f32>)>> = Mutex::new(None);
/// The sound of the last measured voice.
static TAKEN: Mutex<Vec<f32>> = Mutex::new(Vec::new());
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
    if lock(&LIVE).is_none() {
        fresh::nets::free();
    }
    *lock(&METERS) = None;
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
    *lock(&VOICE) = Some((Vec::new(), Vec::new()));
    std::thread::sleep(time);
    let (pieces, sound) = lock(&VOICE).take()?;
    let level = voice_level(&pieces)?;
    *lock(&TAKEN) = sound;
    Some(level)
}

pub fn taken() -> Vec<f32> {
    lock(&TAKEN).clone()
}

pub fn test_listen(on: bool) {
    LISTEN.store(on, Ordering::Relaxed);
}

pub fn test_peak() -> f32 {
    f32::from_bits(PEAK.swap(0, Ordering::Relaxed))
}

pub fn test_meters() -> Meters {
    lock(&METERS).take().unwrap_or(Meters::SILENCE)
}

/// Show what the chain did with the last chunk.
fn show(chain: &Chain) {
    PEAK.fetch_max(chain.peak().to_bits(), Ordering::Relaxed);
    lock(&METERS)
        .get_or_insert(*chain.meters())
        .join(chain.meters());
}

pub fn test_spectrum() -> Spectrum {
    // The copy is made under the lock, the counting is not: the sound must not wait.
    let sound = lock(&ANALYZER).clone();
    sound.spectrum(RATE as f32)
}

/// The chosen device or, if missing, the default communication device. It is opened by its name and
/// not as "the communication device": otherwise Windows takes the stream for a call and turns down
/// all other programs, sometimes even when the person has told it not to.
fn device(id: &str, direction: Direction) -> Result<Device, wasapi::WasapiError> {
    let all = DeviceEnumerator::new()?;
    if !id.is_empty()
        && let Ok(d) = all.get_device(id)
    {
        return Ok(d);
    }
    let call = all.get_default_device_for_role(direction, Role::Communications)?;
    all.get_device(&call.get_id()?)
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
    /// No more than this (bytes, 100 ms) is kept in the queue: otherwise the voice lags.
    const QUEUE_MAX: usize = RATE as usize / 10 * STEREO;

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
    let mut live = None;
    let mut heard = Vec::<f32>::new();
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
        // The meter and the equalizer show the sample while it is playing.
        let shown = !PLAYING.load(Ordering::Relaxed);
        if shown {
            lock(&ANALYZER).before.push(&samples);
        }
        if let Some((_, sound)) = lock(&VOICE).as_mut() {
            sound.extend_from_slice(&samples);
        }
        if let Some(l) = lock(&LEARNER).as_mut() {
            l.push(&samples);
        }
        // The new processing works only for the ears: the meters, the calibration and the modules
        // belong to the old one, and it costs nothing.
        let listen = LISTEN.load(Ordering::Relaxed);
        heard.clone_from(&samples);
        let new = if listen {
            process_new(&mut live, &mut heard, 1.0, RATE)
        } else {
            live = None;
            false
        };
        chain.process(&mut samples, 1.0, now);
        if !new {
            heard.clone_from(&samples);
        }
        if let Some((pieces, _)) = lock(&VOICE).as_mut()
            && !samples.is_empty()
        {
            pieces.push(chain.level_db());
        }
        if shown {
            lock(&ANALYZER).after.push(&samples);
            show(&chain);
        }

        let Some((render, client)) = &output else {
            continue;
        };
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
                heard
                    .iter()
                    .flat_map(|s| [*s, *s])
                    .flat_map(f32::to_le_bytes),
            );
            let extra = queue.len().saturating_sub(QUEUE_MAX);
            queue.drain(..extra);
            let free = client.get_available_space_in_frames()? as usize;
            render.write_to_device_from_deque(free.min(queue.len() / STEREO), &mut queue, None)?;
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

// --- The voice sample ---

static PLAYER: Mutex<Option<Test>> = Mutex::new(None);
static PLAYING: AtomicBool = AtomicBool::new(false);
/// How many samples have been played.
static PLAYED: AtomicU32 = AtomicU32::new(0);
static LENGTH: AtomicU32 = AtomicU32::new(0);

pub fn sample_play(sound: Vec<f32>, speaker: String) {
    sample_stop();
    if sound.is_empty() {
        return;
    }
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    LENGTH.store(sound.len() as u32, Ordering::Relaxed);
    PLAYED.store(0, Ordering::Relaxed);
    PLAYING.store(true, Ordering::Relaxed);
    let thread = std::thread::spawn(move || {
        // No speakers: the interface sees that nothing is playing.
        let _ = run_sample(&sound, &speaker, &flag);
        PLAYING.store(false, Ordering::Relaxed);
    });
    *lock(&PLAYER) = Some(Test { stop, thread });
}

pub fn sample_stop() {
    let player = lock(&PLAYER).take();
    if let Some(p) = player {
        p.stop.store(true, Ordering::Relaxed);
        let _ = p.thread.join();
    }
}

pub fn sample_position() -> Option<f32> {
    PLAYING
        .load(Ordering::Relaxed)
        .then(|| PLAYED.load(Ordering::Relaxed) as f32 / LENGTH.load(Ordering::Relaxed) as f32)
}

/// Over and over until told to stop.
fn run_sample(sound: &[f32], speaker: &str, stop: &AtomicBool) -> Result<(), wasapi::WasapiError> {
    const PIECE: usize = sample::RATE as usize / 100;
    /// Silence before the sample starts again.
    const PAUSE: Duration = Duration::from_millis(400);

    let _ = wasapi::initialize_mta();
    let client = open(speaker, Direction::Render)?;
    let render = client.get_audiorenderclient()?;
    client.start_stream()?;
    let mut queue = VecDeque::<u8>::new();
    while !stop.load(Ordering::Relaxed) {
        // As at the start of a call: the gain is the one for the usual voice.
        let voice = settings().voice;
        let start = voice.normal_db.map_or_else(auto_gain_db, gain_for);
        let mut chain = Chain::new(sample::RATE, start);
        for (i, piece) in sound.chunks(PIECE).enumerate() {
            if stop.load(Ordering::Relaxed) {
                break;
            }
            let now = *settings();
            let mut piece = piece.to_vec();
            lock(&ANALYZER).before.push(&piece);
            chain.process(&mut piece, 1.0, now);
            lock(&ANALYZER).after.push(&piece);
            show(&chain);
            PLAYED.store((i * PIECE) as u32, Ordering::Relaxed);
            queue.extend(
                piece
                    .iter()
                    .flat_map(|s| [*s, *s])
                    .flat_map(f32::to_le_bytes),
            );
            // Not more than 50 ms ahead: another choice is heard at once.
            while (client.get_current_padding()? as usize) > PIECE * 5 {
                std::thread::sleep(Duration::from_millis(3));
            }
            let free = client.get_available_space_in_frames()? as usize;
            let frames = free.min(queue.len() / STEREO);
            render.write_to_device_from_deque(frames, &mut queue, None)?;
        }
        let pause = Instant::now();
        while pause.elapsed() < PAUSE && !stop.load(Ordering::Relaxed) {
            std::thread::sleep(Duration::from_millis(10));
        }
    }
    let _ = client.stop_stream();
    Ok(())
}
