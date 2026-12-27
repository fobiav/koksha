//! What the microphone really gives, whatever the system says about it. A headset at 16 kHz is
//! often shown as 48: the system fills the rest with nothing. The top of the spectrum tells: a
//! voice fades towards high frequencies slowly, a converted sound falls off a cliff.

use crate::listen::HOP;
use crate::spectrum::{NUMBERS, Spectrum};

/// Hz: where the sound of common rates ends (8, 11, 16, 22, 32 kHz).
const ENDS: [f32; 5] = [4_000.0, 5_500.0, 8_000.0, 11_000.0, 16_000.0];
/// A cliff is at least this high, dB.
const CLIFF: f32 = 22.0;

#[derive(Default)]
pub struct Probe {
    spectrum: Spectrum,
    power: Vec<f32>,
    pieces: u32,
}

impl Probe {
    /// Pieces at 48 kHz in which somebody speaks.
    pub fn hear(&mut self, piece: &[f32; HOP]) {
        let mut numbers = [0.0; NUMBERS];
        self.spectrum.split(piece, &mut numbers);
        self.power.resize(HOP + 1, 0.0);
        for (sum, c) in self.power.iter_mut().zip(numbers.as_chunks::<2>().0) {
            *sum += c[0] * c[0] + c[1] * c[1];
        }
        self.pieces += 1;
    }

    /// The highest frequency there is, Hz; `None` until enough has been heard.
    pub fn top(&self) -> Option<f32> {
        if self.pieces < 40 {
            return None;
        }
        let mean = |from: f32, to: f32| {
            let (a, b) = ((from / 50.0) as usize, (to / 50.0) as usize);
            let sum: f32 = self.power[a..b].iter().sum();
            10.0 * (sum / (b - a) as f32 / self.pieces as f32 + 1e-12).log10()
        };
        let cliff =
            |end: &&f32| mean(**end * 0.8, **end * 0.92) - mean(**end * 1.06, **end * 1.3) > CLIFF;
        Some(ENDS.iter().find(cliff).copied().unwrap_or(24_000.0))
    }
}
