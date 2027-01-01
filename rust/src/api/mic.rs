//! Microphone: what is done to its sound, and its test (a thin layer over [`crate::mic`]).

use std::path::Path;
use std::time::Duration;

use flutter_rust_bridge::frb;

use crate::error::{CoreError, CoreErrorKind};
use crate::mic::fresh::{self, State};
use crate::mic::{
    self, AUTO_TARGET, Band, Compressor, DeEss, EQ_MAX, Gate, Limiter, LowCut, Meters, MicSettings,
    Module, NOISE_POINTS, Noise, ORDER, TestOptions, VoiceRange,
};

/// Whether the app processes the microphone itself on this system and can test it.
#[frb(sync)]
pub fn mic_supported() -> bool {
    mic::supported()
}

/// Low cut: frequencies below `hz` fall by `slope` dB per octave (6, 12, 24 or 48).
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

/// Gate: below `threshold_db` the microphone gets quieter by `reduce_db` (60 is silence), `hold_ms`
/// after the last loud sound and over `release_ms`.
pub struct MicGate {
    pub threshold_db: f32,
    pub reduce_db: f32,
    pub hold_ms: f32,
    pub release_ms: f32,
}

/// De-esser: "s" and "sh" above `hz` get quieter by up to `reduce_db`.
pub struct MicDeEsser {
    pub hz: f32,
    pub reduce_db: f32,
}

/// Compressor: `ratio` dB above the threshold become one, the start is smooth over `knee_db`, then
/// everything gets louder by `makeup_db`.
pub struct MicCompressor {
    pub threshold_db: f32,
    pub ratio: f32,
    pub attack_ms: f32,
    pub release_ms: f32,
    pub knee_db: f32,
    pub makeup_db: f32,
}

/// What every module is doing, dB: peaks of the sound and changes of the volume.
pub struct MicMeters {
    pub input: f32,
    pub output: f32,
    pub gate: f32,
    pub auto_gain: f32,
    pub deess: f32,
    pub compressor_input: f32,
    pub compressor: f32,
    pub limiter: f32,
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

/// What can be moved; `Voice` is the block with the neural cleaning, clicks and the volume.
#[derive(Clone, Copy)]
pub enum MicModule {
    Noise,
    Eq,
    Voice,
    Gate,
    DeEsser,
    Compressor,
}

/// Microphone processing (see [`MicSettings`]).
pub struct MicOptions {
    /// Every module once; anything else means the usual order.
    pub order: Vec<MicModule>,
    pub voice: Option<MicVoice>,
    /// Draw the tops of the wave that the microphone has cut off, before all modules.
    pub declip: bool,
    pub noise: Option<MicNoise>,
    /// Remove clicks of the mouse and the keyboard without the network.
    pub clicks: bool,
    pub gate: Option<MicGate>,
    /// Without an automatic gain.
    pub gain_db: f32,
    pub low_cut: Option<MicLowCut>,
    pub eq: Vec<MicBand>,
    /// The volume the older automatic gain brings the voice to, dB.
    pub auto_gain_to: Option<f32>,
    /// Volume of the whisper, of the usual voice and of the shout measured by [`mic_measure_voice`], dB.
    pub whisper_db: Option<f32>,
    pub normal_db: Option<f32>,
    pub shout_db: Option<f32>,
    pub deess: Option<MicDeEsser>,
    pub compressor: Option<MicCompressor>,
    pub limiter: Option<MicLimiter>,
}

/// The neural cleaning of the voice and what comes with it.
pub struct MicVoice {
    /// How much the noise is lowered at most, dB; 0: not at all.
    pub noise_db: f32,
    /// How much loud words are lowered, 0…1.
    pub even: f32,
    pub clicks: bool,
    /// Silence between words, 0…1.
    pub silence: f32,
    /// The hum below a voice and the air of "b" and "p".
    pub lows: bool,
    /// Bring the voice to `target_db`.
    pub gain: bool,
    pub target_db: f32,
    /// Draw the tops of the wave that the microphone has cut off.
    pub declip: bool,
}

/// How the networks are doing.
pub enum MicVoiceState {
    Fine,
    /// Have not started; see [`mic_voice_problem`].
    Broken,
    /// Too much for this computer, so the noise stays.
    Slow,
}

/// The microphone sound by frequency, dB: from 20 Hz to 20 kHz in equal steps of pitch, before and
/// after the processing.
pub struct MicSpectrum {
    pub before: Vec<f32>,
    pub after: Vec<f32>,
}

/// Where others hear my voice from: `pan` from -1 (the left ear) to 1 (the right one), `distance`
/// from 0 (close) to 1 (far).
#[frb(sync)]
pub fn mic_place(pan: f32, distance: f32) {
    #[cfg(windows)]
    crate::stereo::set_place(mic::place::Place { pan, distance });
    #[cfg(not(windows))]
    let _ = (pan, distance);
}

/// Makes a WebRTC track for the voice in stereo and returns its id; `None`: impossible here. Until
/// [`mic_stereo_play`] it is silent.
#[frb(sync)]
pub fn mic_stereo_open() -> Option<String> {
    #[cfg(windows)]
    {
        crate::stereo::open()
    }
    #[cfg(not(windows))]
    {
        None
    }
}

/// While on, the voice of the call goes to the stereo track `id` and the usual one is silent.
#[frb(sync)]
pub fn mic_stereo_play(id: String, playing: bool) {
    #[cfg(windows)]
    crate::stereo::play(&id, playing);
    #[cfg(not(windows))]
    let _ = (id, playing);
}

#[frb(sync)]
pub fn mic_stereo_close(id: String) {
    #[cfg(windows)]
    crate::stereo::close(&id);
    #[cfg(not(windows))]
    let _ = id;
}

/// Takes effect at once.
#[frb(sync)]
pub fn mic_set(options: MicOptions) {
    mic::set(settings(options));
}

/// `None`: nothing of it is asked for.
fn voice(v: MicVoice) -> Option<fresh::Settings> {
    let noise = v.noise_db > 0.0;
    let chosen = fresh::Settings {
        target_db: v.target_db,
        clean_db: v.noise_db,
        even: v.even,
        silence: if noise { v.silence } else { 0.0 },
        noise,
        clicks: noise && v.clicks,
        lows: v.lows,
        gain: v.gain,
        declip: v.declip,
        ..fresh::Settings::usual()
    };
    (!fresh::untouched(&chosen)).then_some(chosen)
}

/// The modules in the order of the sound; every one of them once, otherwise the usual order.
fn order(asked: &[MicModule]) -> [Module; 6] {
    let modules = asked.iter().map(|m| match m {
        MicModule::Noise => Module::Noise,
        MicModule::Eq => Module::Eq,
        MicModule::Voice => Module::Voice,
        MicModule::Gate => Module::Gate,
        MicModule::DeEsser => Module::DeEss,
        MicModule::Compressor => Module::Compressor,
    });
    <[Module; 6]>::try_from(modules.collect::<Vec<_>>())
        .ok()
        .filter(|o| ORDER.iter().all(|m| o.contains(m)))
        .unwrap_or(ORDER)
}

#[frb(sync)]
pub fn mic_voice_state() -> MicVoiceState {
    match fresh::state() {
        State::Fine => MicVoiceState::Fine,
        State::Broken(_) => MicVoiceState::Broken,
        State::Slow => MicVoiceState::Slow,
    }
}

/// Why the networks have not started, for the journal.
#[frb(sync)]
pub fn mic_voice_problem() -> Option<String> {
    match fresh::state() {
        State::Broken(why) => Some(why),
        _ => None,
    }
}

/// What the cleaning has learned about the microphone: kept for the next talk.
#[frb(sync)]
pub fn mic_voice_memory() -> Vec<f32> {
    fresh::memory()
}

/// What was kept for the chosen microphone; empty: nothing.
#[frb(sync)]
pub fn mic_set_voice_memory(memory: Vec<f32>) {
    fresh::set_memory(memory);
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
        order: order(&options.order),
        voice: options.voice.and_then(voice),
        declip: options.declip,
        noise,
        clicks: options.clicks,
        gate: options.gate.map(|g| Gate {
            threshold_db: g.threshold_db,
            reduce_db: g.reduce_db,
            hold: g.hold_ms / 1000.0,
            release: g.release_ms / 1000.0,
        }),
        gain_db: options
            .auto_gain_to
            .map_or(options.gain_db, |to| to - AUTO_TARGET),
        low_cut: options.low_cut.map(|c| LowCut {
            hz: c.hz,
            slope: c.slope,
        }),
        eq,
        auto_gain: options.auto_gain_to.is_some(),
        range: VoiceRange {
            quiet_db: options.whisper_db,
            normal_db: options.normal_db,
            loud_db: options.shout_db,
        },
        compressor: options.compressor.map(compressor),
        deess: options.deess.map(|d| DeEss {
            hz: d.hz,
            reduce_db: d.reduce_db,
        }),
        limiter: options.limiter.map(|l| Limiter {
            ceiling_db: l.ceiling_db,
            release: l.release_ms / 1000.0,
        }),
    }
}

fn compressor(c: MicCompressor) -> Compressor {
    Compressor {
        threshold_db: c.threshold_db,
        ratio: c.ratio,
        attack: c.attack_ms / 1000.0,
        release: c.release_ms / 1000.0,
        knee_db: c.knee_db,
        makeup_db: c.makeup_db,
    }
}

/// How loud a sound of every volume in `levels` comes out of the compressor, dB: for its graph.
#[frb(sync)]
pub fn mic_compressor_curve(options: MicCompressor, levels: Vec<f32>) -> Vec<f32> {
    let c = compressor(options);
    levels
        .into_iter()
        .map(|l| l + c.change(l) + c.makeup_db)
        .collect()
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

/// Play the voice sample over and over with the processing of the microphone.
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

/// What the modules have been doing since the last call (in the test or while the sample plays).
#[frb(sync)]
pub fn mic_test_meters() -> MicMeters {
    let Meters {
        input,
        output,
        gate,
        auto_gain,
        deess,
        compressor_input,
        compressor,
        limiter,
    } = mic::test_meters();
    MicMeters {
        input,
        output,
        gate,
        auto_gain,
        deess,
        compressor_input,
        compressor,
        limiter,
    }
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
