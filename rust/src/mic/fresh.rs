//! The neural cleaning of the voice (crate `koksha_voice`): its networks, what is
//! remembered about the microphone, and what happens on a computer that is too slow for it.

use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Mutex, MutexGuard};
use std::time::{Duration, Instant};

use koksha_voice::chain::{Chain, Nets};
use koksha_voice::spectrum::NUMBERS;
pub use koksha_voice::voice::Settings;

/// What is known about the chosen microphone, and how many times it has been given from outside.
static MEMORY: Mutex<(u32, Vec<f32>)> = Mutex::new((0, Vec::new()));
/// The networks have turned out to be too much for this computer.
static SLOW: AtomicBool = AtomicBool::new(false);
/// How many times in a row: every time the networks wait longer before they are tried again.
static FALLS: AtomicU32 = AtomicU32::new(0);

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// When the others were last heard in the call.
static OTHERS: Mutex<Option<Instant>> = Mutex::new(None);

/// The sound of the others on its way to the speakers, 10 ms; `full` is the full scale.
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
pub fn others(samples: &[f32], full: f32) {
    /// Quieter than this nothing comes back from the speakers.
    const HEARD: f32 = 0.003;
    if samples.iter().any(|s| s.abs() > HEARD * full) {
        *lock(&OTHERS) = Some(Instant::now());
    }
}

/// The sound needs time to come out, to cross the room and to come back.
fn others_sound() -> bool {
    lock(&OTHERS).is_some_and(|at| at.elapsed() < Duration::from_millis(500))
}

/// How the networks are doing.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum State {
    /// Work, or are not needed.
    Fine,
    /// Could not be started, and why: everything else works without them.
    Broken(String),
    /// Too much for this computer now. Meanwhile noise is left to WebRTC (the interface asks it), and
    /// the networks come back by themselves once there is time for them ([`return_later`]).
    Slow,
}

pub fn state() -> State {
    if let Some(why) = nets::broken() {
        State::Broken(why)
    } else if SLOW.load(Ordering::Relaxed) {
        State::Slow
    } else {
        State::Fine
    }
}

/// The person has changed something or the call is over: worth another try at once.
pub fn try_again() {
    SLOW.store(false, Ordering::Relaxed);
    FALLS.store(0, Ordering::Relaxed);
}

/// The networks wait aside until the computer has time for them, then go to the next stream. They are
/// measured here on a sound nobody hears: a try in the call would be a voice in shreds.
fn return_later(mut nets: Box<dyn Nets + Send>) {
    let falls = FALLS.fetch_add(1, Ordering::Relaxed);
    let pause = Duration::from_secs(10 << falls.min(4));
    std::thread::spawn(move || {
        loop {
            let started = Instant::now();
            while started.elapsed() < pause {
                std::thread::sleep(Duration::from_millis(200));
                if !SLOW.load(Ordering::Relaxed) {
                    // Somebody did not wait: others are loaded when they are needed.
                    return;
                }
            }
            if load_of(nets.as_mut()) < LOAD_BACK {
                nets::give_back(nets);
                SLOW.store(false, Ordering::Relaxed);
                return;
            }
        }
    });
}

/// So little is needed for the networks to come back. Much less than what turns them off, so that they
/// do not come and go.
const LOAD_BACK: f32 = 0.5;

/// Which part of the time of a sound the networks need now.
fn load_of(nets: &mut dyn Nets) -> f32 {
    const PIECES: u32 = 60;
    let mut state = vec![0.0; koksha_voice::clean::STATE];
    let started = Instant::now();
    for i in 0..PIECES {
        let mut spec = std::array::from_fn::<f32, NUMBERS, _>(|j| {
            ((i as usize * NUMBERS + j) as f32 * 0.7).sin() * 0.01
        });
        nets.clean(&mut spec, &mut state);
    }
    started.elapsed().as_secs_f32() / (PIECES as f32 * 0.01)
}

/// The sound stays as it is.
pub fn untouched(s: &Settings) -> bool {
    !(s.noise || s.gain || s.declip) && s.even == 0.0
}

/// What was found for the chosen microphone the last time; empty: nothing.
pub fn set_memory(memory: Vec<f32>) {
    let mut now = lock(&MEMORY);
    *now = (now.0.wrapping_add(1), memory);
}

pub fn memory() -> Vec<f32> {
    lock(&MEMORY).1.clone()
}

/// One stream of sound being processed: a call or the microphone test.
pub struct Live {
    rate: u32,
    chain: Chain,
    /// What the chain has been told: without noise removal until there are networks.
    settings: Settings,
    nets: Option<Box<dyn Nets + Send>>,
    /// Which [`MEMORY`] the chain has started with.
    known: u32,
    pieces: u32,
    /// Lately this part of the time of the sound has been spent on it.
    load: f32,
}

impl Live {
    /// More than this and the sound would soon break up.
    const LOAD_MOST: f32 = 0.7;
    /// The load is an average over about so many seconds.
    const LOAD_TIME: f32 = 2.0;
    /// How often what is learned is kept, in calls of [`Self::process`].
    const KEEP: u32 = 500;

    pub fn new(rate: u32, wanted: Settings) -> Self {
        let nets = if wanted.noise { nets::take() } else { None };
        let settings = Self::possible(wanted, nets.is_some());
        let (known, chain) = Self::start(rate, settings);
        Self {
            rate,
            chain,
            settings,
            nets,
            known,
            pieces: 0,
            load: 0.0,
        }
    }

    fn start(rate: u32, settings: Settings) -> (u32, Chain) {
        let memory = lock(&MEMORY);
        (memory.0, Chain::new(rate, settings, Some(&memory.1)))
    }

    fn possible(wanted: Settings, nets: bool) -> Settings {
        Settings {
            noise: wanted.noise && nets && !SLOW.load(Ordering::Relaxed),
            ..wanted
        }
    }

    /// How much later the sound comes out, seconds.
    pub fn delay(rate: u32, settings: Settings) -> f32 {
        Chain::new(rate, settings, None).delay()
    }

    /// Full scale of the samples is 1.
    pub fn process(&mut self, samples: &mut [f32], wanted: Settings) {
        if samples.is_empty() {
            return;
        }
        let slow = SLOW.load(Ordering::Relaxed);
        if wanted.noise && self.nets.is_none() && !slow {
            self.nets = nets::take();
        }
        let settings = Self::possible(wanted, self.nets.is_some());
        if lock(&MEMORY).0 != self.known {
            // Another microphone.
            (self.known, self.chain) = Self::start(self.rate, settings);
        } else if settings != self.settings {
            self.chain.set(settings);
        }
        self.settings = settings;
        self.chain.others(others_sound());

        let started = Instant::now();
        match &mut self.nets {
            Some(nets) => self.chain.process(samples, nets.as_mut()),
            None => self.chain.process(samples, &mut NoNets),
        }
        self.weigh(started.elapsed().as_secs_f32(), samples.len());

        self.pieces += 1;
        if self.pieces.is_multiple_of(Self::KEEP) && self.chain.report().voice_db.is_some() {
            let mut kept = lock(&MEMORY);
            if kept.0 == self.known {
                kept.1 = self.chain.memory();
            }
        }
    }

    /// A voice with noise is better than a voice in shreds.
    fn weigh(&mut self, spent: f32, samples: usize) {
        let time = samples as f32 / self.rate as f32;
        self.load += (spent / time - self.load) * (time / Self::LOAD_TIME).min(1.0);
        if self.load > Self::LOAD_MOST && self.settings.noise {
            self.load = 0.0;
            if !SLOW.swap(true, Ordering::Relaxed)
                && let Some(nets) = self.nets.take()
            {
                return_later(nets);
            }
        }
    }
}

impl Drop for Live {
    fn drop(&mut self) {
        if let Some(nets) = self.nets.take() {
            nets::give_back(nets);
        }
    }
}

/// While there are no networks: nothing is cleaned and nothing is drawn.
struct NoNets;

impl Nets for NoNets {
    fn clean(&mut self, _: &mut [f32; koksha_voice::spectrum::NUMBERS], _: &mut Vec<f32>) {}

    fn wide(
        &mut self,
        _: &[i16; koksha_voice::listen::HOP / 3],
    ) -> [i16; koksha_voice::listen::HOP] {
        [0; koksha_voice::listen::HOP]
    }
}

/// Loading takes a moment and about 50 MB, so networks are loaded when noise is going to be removed,
/// not in the thread of the sound, and go from one stream to the next.
#[cfg(all(any(windows, target_os = "linux", target_os = "android"), not(test)))]
pub mod nets {
    use std::path::PathBuf;
    use std::sync::Mutex;
    use std::sync::atomic::{AtomicBool, Ordering};

    use koksha_voice::chain::Nets;
    use koksha_voice::native::Native;

    use super::lock;

    static SPARE: Mutex<Option<Box<dyn Nets + Send>>> = Mutex::new(None);
    static LOADING: AtomicBool = AtomicBool::new(false);
    static BROKEN: Mutex<Option<String>> = Mutex::new(None);

    /// Next to the app. Only by the full path: Windows has an old one of its own. A phone finds the
    /// libraries of the app by name, they may not even be files of their own there.
    fn library() -> std::io::Result<PathBuf> {
        if cfg!(target_os = "android") {
            return Ok("libonnxruntime.so".into());
        }
        let name = if cfg!(windows) {
            "onnxruntime.dll"
        } else {
            "lib/libonnxruntime.so.1"
        };
        Ok(std::env::current_exe()?.with_file_name(name))
    }

    pub fn broken() -> Option<String> {
        lock(&BROKEN).clone()
    }

    /// Waits until there are networks for the next stream.
    pub fn load() {
        if broken().is_some() || lock(&SPARE).is_some() || LOADING.swap(true, Ordering::Relaxed) {
            return;
        }
        let loaded = library()
            .map_err(Into::into)
            .and_then(|path| Native::new(&path));
        match loaded {
            Ok(nets) => *lock(&SPARE) = Some(Box::new(nets)),
            Err(e) => *lock(&BROKEN) = Some(e.to_string()),
        }
        LOADING.store(false, Ordering::Relaxed);
    }

    /// Never waits: if there are none, they are being loaded.
    pub fn take() -> Option<Box<dyn Nets + Send>> {
        let spare = lock(&SPARE).take();
        if spare.is_none() && lock(&BROKEN).is_none() && !LOADING.load(Ordering::Relaxed) {
            std::thread::spawn(load);
        }
        spare
    }

    pub fn give_back(nets: Box<dyn Nets + Send>) {
        *lock(&SPARE) = Some(nets);
    }

    /// Nobody needs them for now.
    pub fn free() {
        lock(&SPARE).take();
    }
}

/// Where there are none. Tests are without them everywhere: whether the library lies next to the test
/// must not change anything.
#[cfg(any(test, not(any(windows, target_os = "linux", target_os = "android"))))]
pub mod nets {
    use koksha_voice::chain::Nets;

    pub fn broken() -> Option<String> {
        None
    }

    pub fn take() -> Option<Box<dyn Nets + Send>> {
        None
    }

    pub fn give_back(_: Box<dyn Nets + Send>) {}

    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    pub fn load() {}

    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    pub fn free() {}
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Slower than the sound itself when told so.
    struct Heavy(bool);

    impl Nets for Heavy {
        fn clean(&mut self, _: &mut [f32; koksha_voice::spectrum::NUMBERS], _: &mut Vec<f32>) {
            if self.0 {
                std::thread::sleep(std::time::Duration::from_millis(10));
            }
        }

        fn wide(
            &mut self,
            _: &[i16; koksha_voice::listen::HOP / 3],
        ) -> [i16; koksha_voice::listen::HOP] {
            [0; koksha_voice::listen::HOP]
        }
    }

    fn piece(i: usize) -> Vec<f32> {
        (0..480)
            .map(|j| ((i * 480 + j) as f32 * 0.03).sin() * 0.1)
            .collect()
    }

    // One test: the settings, the memory and the state are the same for the whole process.
    #[test]
    fn a_stream_lives_through_everything() {
        let usual = Settings::usual();
        // Without networks the rest works.
        let mut live = Live::new(48_000, usual);
        assert!(!live.settings.noise && live.settings.gain);
        for i in 0..100 {
            let mut sound = piece(i);
            live.process(&mut sound, usual);
            assert!(sound.iter().all(|s| s.is_finite() && s.abs() < 1.0));
            assert!(i < 10 || sound.iter().any(|s| s.abs() > 0.003));
        }

        // They have come: noise is removed from now on.
        live.nets = Some(Box::new(Heavy(false)));
        live.process(&mut piece(0), usual);
        assert!(live.settings.noise);

        // Another microphone: the chain starts with what is known about it.
        let mut known = live.chain.memory();
        known[0] = 12.0;
        set_memory(known.clone());
        live.process(&mut piece(0), usual);
        assert!((live.chain.memory()[0] - 12.0).abs() < 1.0);
        assert_eq!(memory(), known);
        set_memory(vec![1.0, 2.0]);
        live.process(&mut piece(0), usual);

        // Too much for the computer: the noise stays, the voice goes on.
        assert_eq!(state(), State::Fine);
        live.nets = Some(Box::new(Heavy(true)));
        let mut i = 0;
        while live.settings.noise && i < 600 {
            live.process(&mut piece(i), usual);
            i += 1;
        }
        assert!(i > 50, "a short delay is not a reason: {i}");
        assert_eq!(state(), State::Slow);
        assert!(!live.settings.noise && live.nets.is_none());
        // Something was changed: another try.
        try_again();
        assert_eq!(state(), State::Fine);
    }

    #[test]
    fn networks_come_back_only_when_there_is_time() {
        assert!(load_of(&mut Heavy(true)) > LOAD_BACK);
        assert!(load_of(&mut Heavy(false)) < LOAD_BACK);
    }

    #[test]
    fn nothing_chosen_is_nothing_done() {
        assert!(untouched(&Settings::none()));
        assert!(!untouched(&Settings::usual()));
        assert!(!untouched(&Settings {
            gain: true,
            ..Settings::none()
        }));
    }
}
