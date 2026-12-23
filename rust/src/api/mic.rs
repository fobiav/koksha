//! Sensitivity threshold, gain and microphone test (a thin layer over [`crate::mic`]).

use flutter_rust_bridge::frb;

use crate::mic::{self, MicSettings, TestOptions};

/// Whether this system supports the threshold, gain and microphone test.
#[frb(sync)]
pub fn mic_supported() -> bool {
    mic::supported()
}

/// Microphone processing (see [`MicSettings`]); takes effect at once.
#[frb(sync)]
pub fn mic_set(
    gate_db: Option<f32>,
    gain_db: f32,
    high_pass: bool,
    auto_gain: bool,
    compress: Option<f32>,
    limiter: bool,
) {
    mic::set(MicSettings {
        gate_db,
        gain_db,
        high_pass,
        auto_gain,
        compress,
        limiter,
    });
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

/// Hold the system volume of microphones (during a call).
#[frb(sync)]
pub fn mic_hold_volume(enabled: bool) {
    mic::hold_volume(enabled);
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

pub fn mic_test_stop() {
    mic::test_stop();
}
