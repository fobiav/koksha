//! Sounds made on the spot (a thin layer over [`crate::synth`]).

use flutter_rust_bridge::frb;

use crate::synth::{self, Kind, Piece, Sound, Wave};

pub enum SynthWave {
    Sine,
    Triangle,
    Square,
    Saw,
}

pub enum SynthKind {
    /// A tone that is loud at once and fades: `from` → `to` Hz.
    Knock,
    /// An even note of a tune.
    Note,
    /// Soft noise with everything above `from` → `to` Hz cut off.
    Air,
    /// A short click of bright noise under `from` Hz.
    Snap,
}

/// A part of a sound.
#[frb(non_opaque)]
pub struct SynthPiece {
    pub kind: SynthKind,
    pub wave: SynthWave,
    pub from: f64,
    pub to: f64,
    pub gain: f64,
    /// Seconds.
    pub len: f64,
    /// When it starts, seconds.
    #[frb(default = 0.0)]
    pub at: f64,
    /// How long it grows to its loudest, seconds.
    #[frb(default = 0.004)]
    pub attack: f64,
    /// Hz at the loudest moment of a slowly growing noise; 0: straight from `from` to `to`.
    #[frb(default = 0.0)]
    pub top: f64,
}

/// `lowpass`: only what is lower, Hz. `hall`: a blow that rolls in a big hall, 0…1.
#[frb(sync)]
pub fn synth_play(pieces: Vec<SynthPiece>, volume: f64, lowpass: Option<f64>, hall: Option<f64>) {
    synth::play(Sound {
        pieces: pieces.into_iter().map(piece).collect(),
        volume: volume as f32,
        lowpass: lowpass.map(|v| v as f32),
        hall: hall.map(|v| v as f32),
    });
}

/// The sound of a fire of this strength (0…1); goes on until told 0.
#[frb(sync)]
pub fn synth_fire(level: f64, volume: f64) {
    synth::fire(level as f32, volume as f32);
}

fn piece(p: SynthPiece) -> Piece {
    let wave = match p.wave {
        SynthWave::Sine => Wave::Sine,
        SynthWave::Triangle => Wave::Triangle,
        SynthWave::Square => Wave::Square,
        SynthWave::Saw => Wave::Saw,
    };
    Piece {
        kind: match p.kind {
            SynthKind::Knock => Kind::Knock(wave),
            SynthKind::Note => Kind::Note(wave),
            SynthKind::Air => Kind::Air,
            SynthKind::Snap => Kind::Snap,
        },
        from: p.from as f32,
        to: p.to as f32,
        gain: p.gain as f32,
        len: p.len as f32,
        at: p.at as f32,
        attack: p.attack as f32,
        top: p.top as f32,
    }
}
