//! Takes what programs play (WASAPI process loopback).

use std::collections::{HashMap, VecDeque};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, LazyLock, Mutex, MutexGuard};
use std::time::{Duration, Instant};

use wasapi::{
    AudioClient, DeviceEnumerator, Direction, SampleType, StreamMode, WasapiError, WaveFormat,
};
use windows::Win32::Foundation::{CloseHandle, FILETIME, HWND};
use windows::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, PROCESSENTRY32W, Process32FirstW, Process32NextW, TH32CS_SNAPPROCESS,
};
use windows::Win32::System::Threading::{
    GetProcessTimes, OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION,
};
use windows::Win32::UI::WindowsAndMessaging::GetWindowThreadProcessId;

use super::leak::{Leak, Trail};
use super::{line, pick};
use crate::record::mix::{Queue, RATE, frames};

/// How soon a program that has begun to play is heard. Most have their place in the mixer of Windows
/// long before.
const LOOK: Duration = Duration::from_millis(300);
/// How often what is taken is compared with what we play.
const LISTEN: Duration = Duration::from_secs(1);
/// `apart`: take programs one by one, as when nothing else works. Only for checks.
const WAY: &str = "KOKSHA_STREAM_SOUND";
/// "Everything except us" has not worked on this computer: the next streams do not try it.
static BROKEN: AtomicBool = AtomicBool::new(false);

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// Seconds, for [`Trail`].
fn clock() -> f64 {
    static START: LazyLock<Instant> = LazyLock::new(Instant::now);
    START.elapsed().as_secs_f64()
}

/// Whose sound.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Of {
    /// Everything except this app.
    Others,
    /// What a program plays; if this app was started from it, then without this app.
    Program(u32),
    /// Only this app.
    Us,
}

impl Of {
    /// The program of a window from the list of sources.
    pub fn window(id: &str) -> Option<Self> {
        let hwnd = id.parse::<isize>().ok()?;
        let mut pid = 0;
        // SAFETY: only asks; `pid` outlives the call.
        unsafe {
            GetWindowThreadProcessId(HWND(hwnd as *mut _), Some(&mut pid));
        }
        (pid != 0).then_some(Self::Program(pid))
    }
}

/// The sound of one process.
struct Part {
    process: u32,
    stop: AtomicBool,
    sound: Mutex<Queue>,
    trail: Mutex<Trail>,
}

impl Part {
    /// See [`take`]. `failed` is told why it does not work.
    fn start(process: u32, only: bool, failed: impl FnOnce(String) + Send + 'static) -> Arc<Self> {
        let part = Arc::new(Self {
            process,
            stop: AtomicBool::new(false),
            sound: Mutex::new(Queue::even()),
            trail: Mutex::default(),
        });
        let own = part.clone();
        std::thread::spawn(move || {
            let _ = wasapi::initialize_mta();
            if let Err(e) = take(process, only, &own) {
                failed(e);
            }
        });
        part
    }
}

#[derive(Default)]
struct Inside {
    stop: AtomicBool,
    parts: Mutex<Vec<Arc<Part>>>,
    state: Mutex<String>,
}

impl Inside {
    /// Stops what is not to be heard any more.
    fn keep(&self, keep: impl Fn(&Part) -> bool) {
        lock(&self.parts).retain(|p| {
            let on = keep(p);
            if !on {
                p.stop.store(true, Ordering::Relaxed);
            }
            on
        });
    }

    fn add(&self, part: Arc<Part>) {
        lock(&self.parts).push(part);
    }

    fn say(&self, state: String) {
        *lock(&self.state) = state;
    }
}

/// Sound that is being taken until this is dropped.
pub struct Capture(Arc<Inside>);

impl Capture {
    pub fn start(of: Of) -> Self {
        let inside = Arc::new(Inside::default());
        let own = inside.clone();
        std::thread::spawn(move || {
            run(of, &own);
            own.keep(|_| false);
        });
        Self(inside)
    }

    /// Adds to `out` as much as it holds; what is missing is silence.
    pub fn mix_into(&self, out: &mut [f32]) {
        for part in lock(&self.0.parts).iter() {
            lock(&part.sound).mix_into(out, true);
        }
    }

    pub fn state(&self) -> String {
        lock(&self.0.state).clone()
    }
}

impl Drop for Capture {
    fn drop(&mut self) {
        self.0.stop.store(true, Ordering::Relaxed);
        self.0.keep(|_| false);
    }
}

fn run(of: Of, inside: &Inside) {
    let _ = wasapi::initialize_mta();
    let us = std::process::id();
    let (process, only, within) = match of {
        Of::Us => {
            inside.add(Part::start(us, true, |_| {}));
            while !inside.stop.load(Ordering::Relaxed) {
                std::thread::sleep(LOOK);
            }
            return;
        }
        Of::Others => (us, false, None),
        Of::Program(p) => (p, true, Some(p)),
    };
    // What we play, to look for it in what is taken.
    let ours = Part::start(us, true, |_| {});
    let programs = Programs::now();
    let start = format!("{}; ", output(&programs));
    let apart = std::env::var_os(WAY).is_some_and(|v| v == "apart")
        || (!only && BROKEN.load(Ordering::Relaxed))
        || within.is_some_and(|p| line(us, &|q| programs.parent(q)).any(|q| q == p));
    let why = if apart {
        String::new()
    } else {
        together(process, only, &ours, inside, &start)
    };
    if !inside.stop.load(Ordering::Relaxed) {
        one_by_one(us, within, &ours, inside, &format!("{start}{why}"));
    }
    ours.stop.store(true, Ordering::Relaxed);
}

/// Everything by one capture. Returns why it is not good.
fn together(process: u32, only: bool, ours: &Part, inside: &Inside, start: &str) -> String {
    let error = Arc::new(Mutex::new(None));
    let failed = error.clone();
    let part = Part::start(process, only, move |e| *lock(&failed) = Some(e));
    inside.add(part.clone());
    inside.say(format!(
        "{start}{}",
        if only {
            "one program"
        } else {
            "everything but us"
        }
    ));
    let mut leak = Leak::default();
    let why = loop {
        std::thread::sleep(LISTEN);
        if inside.stop.load(Ordering::Relaxed) {
            return String::new();
        }
        if let Some(e) = lock(&error).take() {
            break format!("does not work together ({e}), ");
        }
        if leak.check(&lock(&ours.trail), &lock(&part.trail)) {
            break "we were heard in it, ".into();
        }
    };
    if !only {
        BROKEN.store(true, Ordering::Relaxed);
    }
    inside.keep(|_| false);
    why
}

/// Follows the programs that play until stopped.
fn one_by_one(us: u32, within: Option<u32>, ours: &Part, inside: &Inside, start: &str) {
    let mut leaks: HashMap<u32, Leak> = HashMap::new();
    let mut left_out: HashMap<u32, String> = HashMap::new();
    let mut listened = Instant::now();
    while !inside.stop.load(Ordering::Relaxed) {
        // An error is a device being changed: next time.
        if let Ok(mut playing) = playing() {
            let programs = Programs::now();
            playing.retain(|p| !left_out.contains_key(p));
            let now = pick(&playing, us, within, |p| programs.parent(p));
            inside.keep(|part| now.contains(&part.process));
            let mut taken: Vec<u32> = lock(&inside.parts).iter().map(|p| p.process).collect();
            for p in now {
                if !taken.contains(&p) {
                    // It may have ended already.
                    inside.add(Part::start(p, true, |_| {}));
                    taken.push(p);
                }
            }
            let names = |all: Vec<String>| match all.is_empty() {
                true => "nothing".to_owned(),
                false => all.join(", "),
            };
            let taken = names(taken.iter().map(|p| programs.name(*p)).collect());
            let without = match left_out.is_empty() {
                true => String::new(),
                false => format!(
                    "; left out, we are heard in them: {}",
                    names(left_out.values().cloned().collect())
                ),
            };
            inside.say(format!("{start}one by one: {taken}{without}"));
            if listened.elapsed() >= LISTEN {
                listened = Instant::now();
                let parts = lock(&inside.parts).clone();
                leaks.retain(|p, _| parts.iter().any(|q| q.process == *p));
                for part in parts {
                    let leak = leaks.entry(part.process).or_default();
                    if leak.check(&lock(&ours.trail), &lock(&part.trail)) {
                        left_out.insert(part.process, programs.name(part.process));
                    }
                }
            }
        }
        std::thread::sleep(LOOK);
    }
}

/// The id of the speaker the system plays to unless told otherwise.
pub fn default_speaker() -> Option<String> {
    let _ = wasapi::initialize_mta();
    DeviceEnumerator::new()
        .and_then(|d| d.get_default_device(Direction::Render))
        .and_then(|d| d.get_id())
        .ok()
}

/// Where the sound goes and who plays, for the journal.
fn output(programs: &Programs) -> String {
    let device = DeviceEnumerator::new()
        .and_then(|d| d.get_default_device(Direction::Render))
        .and_then(|d| d.get_friendlyname())
        .unwrap_or_else(|e| e.to_string());
    let mut playing = playing().unwrap_or_default();
    playing.sort_unstable();
    playing.dedup();
    playing.retain(|p| *p != 0);
    let names: Vec<String> = playing.iter().map(|p| programs.name(*p)).collect();
    format!("to {device}, players: {}", names.join(", "))
}

/// The processes that have a place in the mixer of Windows, on every device.
fn playing() -> Result<Vec<u32>, WasapiError> {
    let mut out = Vec::new();
    let devices = DeviceEnumerator::new()?.get_device_collection(Direction::Render)?;
    for device in &devices {
        let Ok(sessions) = device
            .and_then(|d| d.get_iaudiosessionmanager())
            .and_then(|m| m.get_audiosessionenumerator())
        else {
            continue;
        };
        for i in 0..sessions.get_count()? {
            // A process that shares its place with others has no number.
            if let Ok(p) = sessions.get_session(i).and_then(|s| s.get_process_id()) {
                out.push(p);
            }
        }
    }
    Ok(out)
}

/// The processes of the computer at some moment.
struct Programs(HashMap<u32, (u32, String)>);

impl Programs {
    fn now() -> Self {
        let mut all = HashMap::new();
        // SAFETY: the entry has its size filled in and outlives the calls; the handle is closed.
        unsafe {
            if let Ok(list) = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0) {
                let mut entry = PROCESSENTRY32W {
                    dwSize: size_of::<PROCESSENTRY32W>() as u32,
                    ..Default::default()
                };
                let mut more = Process32FirstW(list, &mut entry);
                while more.is_ok() {
                    let name = entry.szExeFile.split(|c| *c == 0).next().unwrap_or(&[]);
                    all.insert(
                        entry.th32ProcessID,
                        (entry.th32ParentProcessID, String::from_utf16_lossy(name)),
                    );
                    more = Process32NextW(list, &mut entry);
                }
                let _ = CloseHandle(list);
            }
        }
        Self(all)
    }

    fn name(&self, process: u32) -> String {
        self.0
            .get(&process)
            .map_or_else(|| process.to_string(), |(_, name)| name.clone())
    }

    /// Who has started it. That one may have ended, and its number may belong to another program,
    /// which is then younger.
    fn parent(&self, process: u32) -> Option<u32> {
        let above = self.0.get(&process)?.0;
        if above == 0 || !self.0.contains_key(&above) {
            return None;
        }
        match (started(above), started(process)) {
            (Some(a), Some(b)) if a > b => None,
            _ => Some(above),
        }
    }
}

/// When a process has started; `None`: it cannot be asked.
fn started(process: u32) -> Option<u64> {
    let mut at = FILETIME::default();
    let mut rest = [FILETIME::default(); 3];
    let [exit, kernel, user] = &mut rest;
    // SAFETY: the places for the answer outlive the call; the handle is closed.
    unsafe {
        let handle = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, process).ok()?;
        let got = GetProcessTimes(handle, &mut at, exit, kernel, user);
        let _ = CloseHandle(handle);
        got.ok()?;
    }
    Some(u64::from(at.dwHighDateTime) << 32 | u64::from(at.dwLowDateTime))
}

/// The sound of a process with everything it has started (`only`) or of all the others, into `part`
/// until it is stopped.
fn take(process: u32, only: bool, part: &Part) -> Result<(), String> {
    let e = |e: WasapiError| e.to_string();
    let format = WaveFormat::new(32, 32, SampleType::Float, RATE as usize, 2, None);
    let mut client = AudioClient::new_application_loopback_client(process, only).map_err(e)?;
    let mode = StreamMode::EventsShared {
        autoconvert: true,
        buffer_duration_hns: 0,
    };
    client
        .initialize_client(&format, Direction::Capture, mode, None)
        .map_err(e)?;
    let event = client.set_get_eventhandle().map_err(e)?;
    let capture = client.get_audiocaptureclient().map_err(e)?;
    client.start_stream().map_err(e)?;
    let mut bytes = VecDeque::<u8>::new();
    let mut samples = Vec::<f32>::new();
    while !part.stop.load(Ordering::Relaxed) {
        // No packets while nothing plays: wait briefly and check for a stop.
        if event.wait_for_event(100).is_err() {
            continue;
        }
        capture.read_from_device_to_deque(&mut bytes).map_err(e)?;
        samples.clear();
        samples.extend(frames(&mut bytes));
        lock(&part.trail).push(&samples, clock());
        lock(&part.sound).push(samples.iter().copied());
    }
    let _ = client.stop_stream();
    Ok(())
}

#[cfg(test)]
#[expect(
    clippy::unwrap_used,
    reason = "a device that does not work fails the check"
)]
mod tests {
    use super::*;

    /// How loud a tone is in stereo sound (Goertzel), 0…1.
    fn tone(sound: &[f32], hz: f32) -> f32 {
        let k = 2.0 * (std::f32::consts::TAU * hz / RATE as f32).cos();
        let (mut a, mut b) = (0.0f32, 0.0f32);
        for s in sound.iter().step_by(2) {
            (a, b) = (s + k * a - b, a);
        }
        (a * a + b * b - k * a * b).max(0.0).sqrt() / (sound.len() as f32 / 4.0)
    }

    fn hear(of: Of) -> (Vec<f32>, String) {
        let capture = Capture::start(of);
        let mut clock = crate::record::mix::Clock::new();
        let mut out = Vec::new();
        for _ in 0..150 {
            std::thread::sleep(Duration::from_millis(20));
            let mut part = clock.due();
            capture.mix_into(&mut part);
            out.extend(part);
        }
        // Without the start.
        (out.split_off(out.len() / 2), capture.state())
    }

    fn process(name: &str) -> u32 {
        std::env::var(name).unwrap().parse().unwrap()
    }

    /// Plays 440 Hz itself while another program plays 1000 Hz. Needs a sound device, so it is run by
    /// hand: `KOKSHA_TEST_TONE=<process that plays 1000 Hz> KOKSHA_TEST_PARENT=<process that has
    /// started both> cargo test --lib own_sound -- --ignored --nocapture`.
    #[test]
    #[ignore = "needs a sound device and a program that plays"]
    fn own_sound_is_not_taken() {
        let (other, both) = (process("KOKSHA_TEST_TONE"), process("KOKSHA_TEST_PARENT"));
        let stop = Arc::new(AtomicBool::new(false));
        let flag = stop.clone();
        let player = std::thread::spawn(move || {
            let mut at = 0.0f32;
            play(&flag, |out| {
                for s in out.as_chunks_mut::<2>().0 {
                    *s = [0.2 * (std::f32::consts::TAU * at).sin(); 2];
                    at = (at + 440.0 / RATE as f32).fract();
                }
            });
        });
        std::thread::sleep(Duration::from_millis(500));
        let mut bad = Vec::new();
        for (of, us, them) in [
            (Of::Us, true, false),
            (Of::Others, false, true),
            (Of::Program(other), false, true),
            (Of::Program(both), false, true),
        ] {
            let (sound, state) = hear(of);
            let (a, b) = (tone(&sound, 440.0), tone(&sound, 1000.0));
            println!("== {of:?}: ours {a:.4}, theirs {b:.4}, {state}");
            if (a > 0.01) != us || (b > 0.01) != them {
                bad.push(of);
            }
        }
        stop.store(true, Ordering::Relaxed);
        player.join().unwrap();
        assert!(bad.is_empty(), "wrong sound: {bad:?}");
    }

    /// Plays noise while another process ([`a_mixer`]) plays it once more, as a program of a headset
    /// does, and one plays 1000 Hz: the noise must go away, the tone stays.
    #[test]
    #[ignore = "needs a sound device and other programs"]
    fn a_program_that_repeats_us_is_left_out() {
        std::fs::write(
            std::env::var("KOKSHA_TEST_FILE").unwrap(),
            std::process::id().to_string(),
        )
        .unwrap();
        let stop = Arc::new(AtomicBool::new(false));
        let flag = stop.clone();
        let player = std::thread::spawn(move || {
            let mut seed = 1u32;
            play(&flag, |out| {
                for s in out.as_chunks_mut::<2>().0 {
                    seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
                    *s = [0.2 * (seed as f32 / u32::MAX as f32 - 0.5); 2];
                }
            });
        });
        std::thread::sleep(Duration::from_secs(2));
        let capture = Capture::start(Of::Others);
        let mut clock = crate::record::mix::Clock::new();
        let mut last = (0.0, 0.0);
        for second in 1..=20 {
            std::thread::sleep(Duration::from_secs(1));
            // More than the queue holds is thrown away, the rest is enough to measure.
            let _ = clock.due();
            let mut out = vec![0.0; RATE as usize / 25 * 2];
            capture.mix_into(&mut out);
            let all = (out.iter().map(|s| s * s).sum::<f32>() / out.len() as f32).sqrt();
            let theirs = tone(&out, 1000.0) / 2f32.sqrt();
            last = ((all * all - theirs * theirs).max(0.0).sqrt(), theirs);
            println!(
                "== {second} s: noise {:.4}, tone {:.4}, {}",
                last.0,
                last.1,
                capture.state()
            );
        }
        stop.store(true, Ordering::Relaxed);
        player.join().unwrap();
        assert!(last.0 < last.1 / 10.0, "we are still heard");
        assert!(last.1 > 0.01, "the other program is not heard");
    }

    /// The other process of [`a_program_that_repeats_us_is_left_out`].
    #[test]
    #[ignore = "a part of another check"]
    fn a_mixer() {
        let file = std::env::var("KOKSHA_TEST_FILE").unwrap();
        let from = loop {
            match std::fs::read_to_string(&file).map(|s| s.parse()) {
                Ok(Ok(p)) => break p,
                _ => std::thread::sleep(Duration::from_millis(100)),
            }
        };
        let sound = Arc::new(Capture::start(Of::Program(from)));
        let stop = Arc::new(AtomicBool::new(false));
        let flag = stop.clone();
        let player = std::thread::spawn(move || {
            play(&flag, |out| {
                out.fill(0.0);
                sound.mix_into(out);
            });
        });
        std::thread::sleep(Duration::from_secs(30));
        stop.store(true, Ordering::Relaxed);
        player.join().unwrap();
    }

    fn play(stop: &AtomicBool, mut fill: impl FnMut(&mut [f32])) {
        let _ = wasapi::initialize_mta();
        let format = WaveFormat::new(32, 32, SampleType::Float, RATE as usize, 2, None);
        let device = DeviceEnumerator::new()
            .and_then(|d| d.get_default_device(Direction::Render))
            .unwrap();
        let mut client = device.get_iaudioclient().unwrap();
        let mode = StreamMode::PollingShared {
            autoconvert: true,
            buffer_duration_hns: 1_000_000,
        };
        client
            .initialize_client(&format, Direction::Render, mode, None)
            .unwrap();
        let render = client.get_audiorenderclient().unwrap();
        client.start_stream().unwrap();
        while !stop.load(Ordering::Relaxed) {
            let free = client.get_available_space_in_frames().unwrap();
            let mut sound = vec![0.0; free as usize * 2];
            fill(&mut sound);
            let bytes: Vec<u8> = sound.iter().flat_map(|s| s.to_le_bytes()).collect();
            render.write_to_device(&bytes, None).unwrap();
            std::thread::sleep(Duration::from_millis(20));
        }
    }
}
