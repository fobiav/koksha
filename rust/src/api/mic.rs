//! Filters, sensitivity threshold, gain and microphone test (a thin layer over [`crate::mic`]).

use std::path::Path;
use std::time::Duration;

use flutter_rust_bridge::frb;

use crate::error::{CoreError, CoreErrorKind};
use crate::mic::{
    self, Band, EQ_MAX, Limiter, LowCut, MicSettings, NOISE_POINTS, Noise, TestOptions, VoiceRange,
};

/// Whether this system supports the threshold, gain and microphone test.
#[frb(sync)]
pub fn mic_supported() -> bool {
    mic::supported()
}

/// Low cut: frequencies below `hz` fall by `slope` dB per octave (12, 24 or 48).
pub struct MicLowCut {
    pub hz: f32,
    pub slope: u32,
}

/// An equalizer point: around `hz` the sound changes by `gain_db`; the bigger `q`, the narrower.
pub struct MicBand {
    pub hz: f32,
    pub gain_db: f32,
    pub q: f32,
}

/// Limiter: never louder than `ceiling_db`, recovers in about `release_ms`.
pub struct MicLimiter {
    pub ceiling_db: f32,
    pub release_ms: f32,
}

/// Noise to remove: a sample from [`mic_learn_noise`] and by how many dB to lower it.
pub struct MicNoise {
    pub sample: Vec<f32>,
    pub reduce_db: f32,
}

/// Microphone processing (see [`MicSettings`]).
pub struct MicOptions {
    pub noise: Option<MicNoise>,
    /// Remove clicks of the mouse and the keyboard.
    pub clicks: bool,
    pub gate_db: Option<f32>,
    pub gain_db: f32,
    pub low_cut: Option<MicLowCut>,
    pub eq: Vec<MicBand>,
    pub auto_gain: bool,
    /// Volume of the whisper, of the usual voice and of the shout measured by [`mic_measure_voice`], dB.
    pub whisper_db: Option<f32>,
    pub normal_db: Option<f32>,
    pub shout_db: Option<f32>,
    pub compress: Option<f32>,
    /// Softer "s" and "sh", strength 1…10.
    pub deess: Option<f32>,
    pub limiter: Option<MicLimiter>,
}

/// The microphone sound by frequency, dB: from 20 Hz to 20 kHz in equal steps of pitch, before and
/// after the processing.
pub struct MicSpectrum {
    pub before: Vec<f32>,
    pub after: Vec<f32>,
}

/// Takes effect at once.
#[frb(sync)]
pub fn mic_set(options: MicOptions) {
    mic::set(settings(options));
}

/// Let the voice sample be heard with other settings; `None`: with those of the microphone.
#[frb(sync)]
pub fn mic_preview(options: Option<MicOptions>) {
    mic::preview(options.map(settings));
}

/// How much later the voice comes out with these settings, ms.
#[frb(sync)]
pub fn mic_delay(options: MicOptions) -> f32 {
    mic::delay(&settings(options)) * 1000.0
}

fn settings(options: MicOptions) -> MicSettings {
    let mut eq = [None; EQ_MAX];
    for (to, b) in eq.iter_mut().zip(options.eq) {
        *to = Some(Band {
            hz: b.hz,
            gain_db: b.gain_db,
            q: b.q,
        });
    }
    let noise = options.noise.and_then(|n| {
        // A damaged sample is as good as none.
        let sample = <[f32; NOISE_POINTS]>::try_from(n.sample).ok()?;
        Some(Noise {
            sample,
            reduce_db: n.reduce_db,
        })
    });
    MicSettings {
        noise,
        clicks: options.clicks,
        gate_db: options.gate_db,
        gain_db: options.gain_db,
        low_cut: options.low_cut.map(|c| LowCut {
            hz: c.hz,
            slope: c.slope,
        }),
        eq,
        auto_gain: options.auto_gain,
        voice: VoiceRange {
            quiet_db: options.whisper_db,
            normal_db: options.normal_db,
            loud_db: options.shout_db,
        },
        compress: options.compress,
        deess: options.deess,
        limiter: options.limiter.map(|l| Limiter {
            ceiling_db: l.ceiling_db,
            release: l.release_ms / 1000.0,
        }),
    }
}

/// How the low cut and the equalizer change every frequency of [`MicSpectrum`], dB.
#[frb(sync)]
pub fn mic_response() -> Vec<f32> {
    mic::response()
}

/// The automatic gain found for the call microphone, dB.
#[frb(sync)]
pub fn mic_auto_gain() -> f32 {
    mic::auto_gain_db()
}

/// Start with a gain found earlier.
#[frb(sync)]
pub fn mic_set_auto_gain(db: f32) {
    mic::set_auto_gain_db(db);
}

/// The gain that brings a voice of this volume to the usual one, dB.
#[frb(sync)]
pub fn mic_gain_for(voice_db: f32) -> f32 {
    mic::gain_for(voice_db)
}

/// Hold the system volume of microphones (during a call).
#[frb(sync)]
pub fn mic_hold_volume(enabled: bool) {
    mic::hold_volume(enabled);
}

/// Make sure that WebRTC can open the sound cards of this computer (before connecting to a call).
pub fn mic_prepare() {
    mic::prepare();
}

/// Attach processing to the call microphone (after connecting to it).
#[frb(sync)]
pub fn mic_attach() -> bool {
    mic::attach()
}

/// Start the microphone test; devices are given by `id`, empty means default.
pub fn mic_test_start(microphone: String, speaker: String) {
    mic::test_start(TestOptions {
        microphone,
        speaker,
    });
}

/// Record the noise of the room from the running test (about 4 seconds, nobody speaks): loudness by
/// frequency, dB. Empty: the test is not running or nothing is heard.
pub fn mic_learn_noise() -> Vec<f32> {
    mic::learn_noise().map(Vec::from).unwrap_or_default()
}

/// Volume of the voice in the running test over the next `ms` milliseconds, dB. `None`: nobody
/// spoke.
pub fn mic_measure_voice(ms: u32) -> Option<f32> {
    mic::measure_voice(Duration::from_millis(ms.into()))
}

fn broken(e: std::io::Error) -> CoreError {
    CoreError::new(CoreErrorKind::Io, format!("voice sample: {e}"))
}

/// Keep the voice that [`mic_measure_voice`] has just heard as the sample; `more`: after what is
/// already in the file.
pub fn mic_sample_keep(path: String, more: bool) -> Result<(), CoreError> {
    mic::sample_keep(Path::new(&path), more).map_err(broken)
}

/// The equalizer that suits the voice [`mic_measure_voice`] has just heard; empty: nothing to
/// correct.
pub fn mic_voice_tone() -> Vec<MicBand> {
    mic::voice_tone()
        .into_iter()
        .map(|b| MicBand {
            hz: b.hz,
            gain_db: b.gain_db,
            q: b.q,
        })
        .collect()
}

/// Play the voice sample over and over with the processing (see [`mic_preview`]).
pub fn mic_sample_play(path: String, speaker: String) -> Result<(), CoreError> {
    mic::sample_play(Path::new(&path), speaker).map_err(broken)
}

#[frb(sync)]
pub fn mic_sample_stop() {
    mic::sample_stop();
}

/// Which part of the sample has been played, 0…1; `None`: it is not playing.
#[frb(sync)]
pub fn mic_sample_position() -> Option<f32> {
    mic::sample_position()
}

/// "Hear myself".
#[frb(sync)]
pub fn mic_test_listen(enabled: bool) {
    mic::test_listen(enabled);
}

/// Microphone volume since the last call, dB (0 is the maximum).
#[frb(sync)]
pub fn mic_test_level() -> f32 {
    mic::test_level()
}

/// The sound of the test by frequency, right now (empty: no sound yet).
#[frb(sync)]
pub fn mic_test_spectrum() -> MicSpectrum {
    let s = mic::test_spectrum();
    MicSpectrum {
        before: s.before,
        after: s.after,
    }
}

pub fn mic_test_stop() {
    mic::test_stop();
}
