//! Whether a person's voice cords sound right now: a wave that repeats 70…400 times a second.
//! Neither noise nor keys do that, so it is a proof of a voice that does not depend on a network.

use crate::listen::HOP;

/// 48 kHz to 8.
const DOWN: usize = 6;
const LAGS: std::ops::Range<usize> = 20..115;
const LOOK: usize = 160;
const ALIKE: f32 = 0.8;

pub struct Pitch {
    past: Vec<f32>,
    /// Pieces in a row with a voice.
    pub lasts: u32,
}

impl Default for Pitch {
    fn default() -> Self {
        Self {
            past: vec![0.0; LOOK + LAGS.end],
            lasts: 0,
        }
    }
}

impl Pitch {
    pub fn hear(&mut self, piece: &[f32; HOP]) {
        self.past.drain(..HOP / DOWN);
        self.past.extend(
            piece
                .as_chunks::<DOWN>()
                .0
                .iter()
                .map(|c| c.iter().sum::<f32>() / DOWN as f32),
        );
        let now = &self.past[LAGS.end..];
        let power = |x: &[f32]| x.iter().map(|s| s * s).sum::<f32>();
        let own = power(now);
        let best = LAGS
            .map(|lag| {
                let was = &self.past[LAGS.end - lag..LAGS.end - lag + LOOK];
                let both: f32 = now.iter().zip(was).map(|(a, b)| a * b).sum();
                both / (own * power(was)).sqrt().max(1e-9)
            })
            .fold(0.0, f32::max);
        self.lasts = if best > ALIKE { self.lasts + 1 } else { 0 };
    }
}
