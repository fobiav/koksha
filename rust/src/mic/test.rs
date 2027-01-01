//! "Hear myself", the measurements made with it and the player of the voice sample. A sound stream of
//! its own, a call is not disturbed.

use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use super::card::{Input, Output};
use super::dsp::{Meters, voice_level};
use super::noise::{Learner, NOISE_POINTS};
use super::spectrum::{Analyzer, Spectrum};
use super::whole::Whole;
use super::{TestOptions, auto_gain_db, call, fresh, gain_for, lock, sample, settings};

const RATE: u32 = sample::RATE;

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
    if !call::busy() {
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
fn show(chain: &Whole) {
    PEAK.fetch_max(chain.peak().to_bits(), Ordering::Relaxed);
    lock(&METERS)
        .get_or_insert(chain.meters())
        .join(&chain.meters());
}

pub fn test_spectrum() -> Spectrum {
    // The copy is made under the lock, the counting is not: the sound must not wait.
    let sound = lock(&ANALYZER).clone();
    sound.spectrum(RATE as f32)
}

fn run_test(options: &TestOptions, stop: &AtomicBool) -> Option<()> {
    let mut input = Input::open(&options.microphone)?;
    // The level is seen even without headphones or speakers.
    let mut output = None;
    let mut playing = false;

    let mut chain = Whole::new(RATE, auto_gain_db());
    let mut samples = Vec::<f32>::new();
    while !stop.load(Ordering::Relaxed) {
        samples.clear();
        input.read(&mut samples)?;
        if samples.is_empty() {
            continue;
        }
        let mut now = *settings();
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
        // The networks cost much: they work only for the ears and for a gate that comes after them.
        let listen = LISTEN.load(Ordering::Relaxed);
        if !shown || !(listen || now.gate.is_some()) {
            now.voice = None;
        }
        chain.process(&mut samples, 1.0, &now);
        if let Some((pieces, _)) = lock(&VOICE).as_mut() {
            pieces.push(chain.level_db());
        }
        if shown {
            lock(&ANALYZER).after.push(&samples);
            show(&chain);
        }

        if listen != playing {
            output = listen.then(|| Output::open(&options.speaker)).flatten();
            playing = listen;
        }
        if output.as_mut().is_some_and(|o| !o.offer(&samples)) {
            output = None;
        }
    }
    Some(())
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
fn run_sample(sound: &[f32], speaker: &str, stop: &AtomicBool) -> Option<()> {
    const PIECE: usize = RATE as usize / 100;
    /// Silence before the sample starts again.
    const PAUSE: Duration = Duration::from_millis(400);

    let mut output = Output::open(speaker)?;
    while !stop.load(Ordering::Relaxed) {
        // As at the start of a call: the gain is the one for the usual voice.
        let range = settings().range;
        let start = range.normal_db.map_or_else(auto_gain_db, gain_for);
        let mut chain = Whole::new(RATE, start);
        for (i, piece) in sound.chunks(PIECE).enumerate() {
            if stop.load(Ordering::Relaxed) {
                break;
            }
            let now = *settings();
            let mut piece = piece.to_vec();
            lock(&ANALYZER).before.push(&piece);
            chain.process(&mut piece, 1.0, &now);
            lock(&ANALYZER).after.push(&piece);
            show(&chain);
            PLAYED.store((i * PIECE) as u32, Ordering::Relaxed);
            output.play(&piece).then_some(())?;
        }
        let pause = Instant::now();
        while pause.elapsed() < PAUSE && !stop.load(Ordering::Relaxed) {
            std::thread::sleep(Duration::from_millis(10));
        }
    }
    Some(())
}
