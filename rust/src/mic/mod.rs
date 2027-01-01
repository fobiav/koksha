//! Microphone: own processing on top of WebRTC and the "Hear myself" test with a level meter. The
//! usual processing is the neural cleaning of [`fresh`]; those who tune the sound themselves put the
//! modules of [`dsp`] around it, [`whole`] joins them. Windows, Linux and Android: [`call`] is the way
//! into a call; [`card`], not on a phone, is the sound of the system for the test.
//!
//! There is one set of settings per app: the call and the test take them from [`set`].

// Elsewhere there is nothing to attach the processing to, but tests check it. A phone has no test of
// the microphone.
#[cfg(any(windows, target_os = "linux", target_os = "android"))]
mod call;
#[cfg(any(windows, target_os = "linux"))]
mod card;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod clicks;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod deess;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod dsp;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod filter;
#[cfg(windows)]
mod format;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
pub mod fresh;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod noise;
// The way into a call in stereo is only for Windows.
#[cfg_attr(not(windows), allow(dead_code))]
pub(crate) mod place;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod sample;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod spectrum;
#[cfg(any(windows, target_os = "linux"))]
mod test;
#[cfg(windows)]
mod volume;
#[cfg_attr(not(any(windows, target_os = "linux")), allow(dead_code))]
mod whole;
#[cfg(windows)]
pub(crate) use call::{Tap, call_level, tap};

use std::path::Path;
use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::{Mutex, MutexGuard};
use std::time::Duration;

pub use deess::DeEss;
pub use dsp::{
    AUTO_TARGET, Compressor, EQ_MAX, Gate, Limiter, Meters, MicSettings, Module, ORDER, VoiceRange,
};
pub use filter::{Band, LowCut};
pub use noise::{NOISE_POINTS, Noise};
pub use spectrum::Spectrum;

static SETTINGS: Mutex<MicSettings> = Mutex::new(MicSettings::NOTHING);

/// The automatic gain found for the call microphone, dB (`f32` as bits).
static AUTO_DB: AtomicU32 = AtomicU32::new(0);

/// The automatic gain found during a call: the interface remembers it for the microphone.
pub fn auto_gain_db() -> f32 {
    f32::from_bits(AUTO_DB.load(Ordering::Relaxed))
}

/// Start with the gain found for this microphone earlier.
pub fn set_auto_gain_db(db: f32) {
    AUTO_DB.store(db.to_bits(), Ordering::Relaxed);
    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    call::set_auto_gain_db(db);
}

/// The automatic gain for a voice measured by [`measure_voice`], dB.
pub fn gain_for(voice_db: f32) -> f32 {
    dsp::gain_for(voice_db)
}

/// Hold the system microphone volume during a call: only a person can move it in the sound
/// settings. Letting it go means that the call is over.
pub fn hold_volume(on: bool) {
    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    {
        #[cfg(windows)]
        volume::hold(on);
        if !on {
            call::rest();
        }
    }
    #[cfg(not(any(windows, target_os = "linux", target_os = "android")))]
    let _ = on;
}

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

fn settings() -> MutexGuard<'static, MicSettings> {
    lock(&SETTINGS)
}

/// How much later the voice comes out with these settings, seconds.
pub fn delay(settings: &MicSettings) -> f32 {
    whole::Whole::delay(sample::RATE, settings)
}

/// Whether the app processes the microphone itself on this system.
pub fn supported() -> bool {
    cfg!(any(windows, target_os = "linux", target_os = "android"))
}

/// Takes effect at once.
pub fn set(new: MicSettings) {
    let mut now = settings();
    if now.voice != new.voice {
        fresh::try_again();
    }
    *now = new;
}

/// Make sure that WebRTC can open the sound cards of this computer and load what the processing needs.
/// Call before connecting to a call.
pub fn prepare() {
    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    {
        #[cfg(windows)]
        format::prepare();
        call::rest();
        if settings().voice.is_some_and(|v| v.noise) {
            fresh::nets::load();
        }
    }
}

/// Attach processing to the call microphone. Call after connecting to a call, from the interface
/// thread. `false`: failed, the sound goes as is.
pub fn attach() -> bool {
    #[cfg(any(windows, target_os = "linux", target_os = "android"))]
    {
        call::attach()
    }
    #[cfg(not(any(windows, target_os = "linux", target_os = "android")))]
    {
        false
    }
}

/// Microphone test: which device to listen to and where to play (empty means default).
#[derive(Debug, Clone, Default)]
pub struct TestOptions {
    pub microphone: String,
    pub speaker: String,
}

/// Start the test (the previous one ends).
pub fn test_start(options: TestOptions) {
    #[cfg(any(windows, target_os = "linux"))]
    test::test_start(options);
    #[cfg(not(any(windows, target_os = "linux")))]
    drop(options);
}

/// Listen to the noise of the running test for a few seconds (nobody speaks) and make a sample of
/// it. `None`: the test is not running or nothing is heard.
pub fn learn_noise() -> Option<[f32; NOISE_POINTS]> {
    #[cfg(any(windows, target_os = "linux"))]
    {
        test::learn_noise()
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    {
        None
    }
}

/// Volume of the voice in the running test over `time`, dB. `None`: nobody spoke.
pub fn measure_voice(time: Duration) -> Option<f32> {
    #[cfg(any(windows, target_os = "linux"))]
    {
        test::measure_voice(time)
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    {
        let _ = time;
        None
    }
}

/// Keep what [`measure_voice`] has just heard as the voice sample; `more`: after what is already in
/// the file.
pub fn sample_keep(path: &Path, more: bool) -> std::io::Result<()> {
    #[cfg(any(windows, target_os = "linux"))]
    let taken = test::taken();
    #[cfg(not(any(windows, target_os = "linux")))]
    let taken = Vec::new();
    sample::save(path, sample::trim(&taken), more)
}

/// The equalizer for the voice that [`measure_voice`] has just heard; empty: nothing to correct.
pub fn voice_tone() -> Vec<Band> {
    #[cfg(any(windows, target_os = "linux"))]
    let taken = test::taken();
    #[cfg(not(any(windows, target_os = "linux")))]
    let taken = Vec::new();
    sample::tone(&taken)
}

/// Play the sample over and over, processed like the microphone.
pub fn sample_play(path: &Path, speaker: String) -> std::io::Result<()> {
    let sound = sample::load(path)?;
    #[cfg(any(windows, target_os = "linux"))]
    test::sample_play(sound, speaker);
    #[cfg(not(any(windows, target_os = "linux")))]
    drop((sound, speaker));
    Ok(())
}

pub fn sample_stop() {
    #[cfg(any(windows, target_os = "linux"))]
    test::sample_stop();
}

/// Which part of the sample has been played, 0…1; `None`: it is not playing.
pub fn sample_position() -> Option<f32> {
    #[cfg(any(windows, target_os = "linux"))]
    {
        test::sample_position()
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    {
        None
    }
}

/// Whether to play the own voice to the headphones.
pub fn test_listen(on: bool) {
    #[cfg(any(windows, target_os = "linux"))]
    test::test_listen(on);
    #[cfg(not(any(windows, target_os = "linux")))]
    let _ = on;
}

/// The loudest microphone sound since the last call, dB (0 is the maximum): after the filters, as
/// the threshold hears it.
pub fn test_level() -> f32 {
    #[cfg(any(windows, target_os = "linux"))]
    let peak = test::test_peak();
    #[cfg(not(any(windows, target_os = "linux")))]
    let peak = 0.0;
    dsp::to_db(peak)
}

/// What every module of the test or of the sample has been doing since the last call.
pub fn test_meters() -> Meters {
    #[cfg(any(windows, target_os = "linux"))]
    {
        test::test_meters()
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    {
        Meters::SILENCE
    }
}

/// The microphone sound of the test by frequency, right now.
pub fn test_spectrum() -> Spectrum {
    #[cfg(any(windows, target_os = "linux"))]
    {
        test::test_spectrum()
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    {
        Spectrum::default()
    }
}

/// How the low cut and the equalizer change every frequency of [`Spectrum`], dB.
pub fn response() -> Vec<f32> {
    let now = *settings();
    filter::response(now.low_cut, &now.eq, &spectrum::frequencies())
}

pub fn test_stop() {
    #[cfg(any(windows, target_os = "linux"))]
    test::test_stop();
}
