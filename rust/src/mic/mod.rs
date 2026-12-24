//! Microphone: own processing (filters, threshold, gain, compressor…) on top of WebRTC and the "Hear myself"
//! test with a level meter. Processing is in [`dsp`], system sound in `windows.rs` (Windows only so
//! far).
//!
//! There is one set of settings per app: the call and the test take them from [`set`].

// Outside Windows there is nothing to attach the processing to, but tests check it.
#[cfg_attr(not(windows), allow(dead_code))]
mod clicks;
#[cfg_attr(not(windows), allow(dead_code))]
mod dsp;
#[cfg_attr(not(windows), allow(dead_code))]
mod filter;
#[cfg(windows)]
mod format;
#[cfg_attr(not(windows), allow(dead_code))]
mod noise;
#[cfg_attr(not(windows), allow(dead_code))]
mod spectrum;
#[cfg(windows)]
mod volume;
#[cfg(windows)]
mod windows;

#[cfg(windows)]
pub(crate) use windows::{Tap, tap};

use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::{Mutex, MutexGuard};
use std::time::Duration;

pub use dsp::{EQ_MAX, Limiter, MicSettings, VoiceRange};
pub use filter::{Band, LowCut};
pub use noise::{NOISE_POINTS, Noise};
pub use spectrum::Spectrum;

static SETTINGS: Mutex<MicSettings> = Mutex::new(MicSettings {
    noise: None,
    clicks: false,
    gate_db: None,
    gain_db: 0.0,
    low_cut: None,
    eq: [None; EQ_MAX],
    auto_gain: false,
    voice: VoiceRange {
        quiet_db: None,
        loud_db: None,
    },
    compress: None,
    limiter: None,
});

/// The automatic gain found for the call microphone, dB (`f32` as bits).
static AUTO_DB: AtomicU32 = AtomicU32::new(0);

/// The automatic gain found during a call: the interface remembers it for the microphone.
pub fn auto_gain_db() -> f32 {
    f32::from_bits(AUTO_DB.load(Ordering::Relaxed))
}

/// Start with the gain found for this microphone earlier.
pub fn set_auto_gain_db(db: f32) {
    AUTO_DB.store(db.to_bits(), Ordering::Relaxed);
    #[cfg(windows)]
    windows::reset_chain();
}

/// The automatic gain for a voice measured by [`measure_voice`], dB.
pub fn gain_for(voice_db: f32) -> f32 {
    dsp::gain_for(voice_db + settings().gain_db)
}

/// Hold the system microphone volume during a call: only a person can move it in the sound
/// settings.
pub fn hold_volume(on: bool) {
    #[cfg(windows)]
    volume::hold(on);
    #[cfg(not(windows))]
    let _ = on;
}

fn settings() -> MutexGuard<'static, MicSettings> {
    SETTINGS.lock().unwrap_or_else(|e| e.into_inner())
}

/// Whether this system supports the threshold, gain and microphone test.
pub fn supported() -> bool {
    cfg!(windows)
}

/// Change the threshold and gain; takes effect at once.
pub fn set(new: MicSettings) {
    *settings() = new;
}

/// Make sure that WebRTC can open the sound cards of this computer. Call before connecting to a call.
pub fn prepare() {
    #[cfg(windows)]
    format::prepare();
}

/// Attach processing to the call microphone. Call after connecting to a call, from the interface
/// thread. `false`: failed, the sound goes as is.
pub fn attach() -> bool {
    #[cfg(windows)]
    {
        windows::attach()
    }
    #[cfg(not(windows))]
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
    #[cfg(windows)]
    windows::test_start(options);
    #[cfg(not(windows))]
    drop(options);
}

/// Listen to the noise of the running test for a few seconds (nobody speaks) and make a sample of
/// it. `None`: the test is not running or nothing is heard.
pub fn learn_noise() -> Option<[f32; NOISE_POINTS]> {
    #[cfg(windows)]
    {
        windows::learn_noise()
    }
    #[cfg(not(windows))]
    {
        None
    }
}

/// Volume of the voice in the running test over `time`, dB. `None`: nobody spoke.
pub fn measure_voice(time: Duration) -> Option<f32> {
    #[cfg(windows)]
    {
        windows::measure_voice(time)
    }
    #[cfg(not(windows))]
    {
        let _ = time;
        None
    }
}

/// Whether to play the own voice to the headphones.
pub fn test_listen(on: bool) {
    #[cfg(windows)]
    windows::test_listen(on);
    #[cfg(not(windows))]
    let _ = on;
}

/// The loudest microphone sound since the last call, dB (0 is the maximum): after the filters, as
/// the threshold hears it.
pub fn test_level() -> f32 {
    #[cfg(windows)]
    let peak = windows::test_peak();
    #[cfg(not(windows))]
    let peak = 0.0;
    dsp::to_db(peak)
}

/// The microphone sound of the test by frequency, right now.
pub fn test_spectrum() -> Spectrum {
    #[cfg(windows)]
    {
        windows::test_spectrum()
    }
    #[cfg(not(windows))]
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
    #[cfg(windows)]
    windows::test_stop();
}
