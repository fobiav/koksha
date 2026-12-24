//! Sound of a call: who is speaking (a thin layer over [`crate::voices`]) and the echo canceller
//! ([`crate::trials`]).

use flutter_rust_bridge::frb;

use crate::{trials, voices};

/// Volumes (0…1) since the last call: of the own microphone and of the tracks from
/// [`voices_watch`] in the same order; `None`: this one cannot be measured here.
pub struct VoiceLevels {
    pub own: Option<f64>,
    pub others: Vec<Option<f64>>,
}

/// Listen to these voice tracks, forget the rest.
#[frb(sync)]
pub fn voices_watch(tracks: Vec<String>) {
    voices::watch(&tracks);
}

#[frb(sync)]
pub fn voices_levels() -> VoiceLevels {
    VoiceLevels {
        own: voices::own_level().map(f64::from),
        others: voices::levels()
            .into_iter()
            .map(|l| l.map(f64::from))
            .collect(),
    }
}

/// Tunes the echo canceller, before the first start of the microphone. `false`: not possible here.
#[frb(sync)]
pub fn echo_tune() -> bool {
    trials::hand_to_sound()
}
