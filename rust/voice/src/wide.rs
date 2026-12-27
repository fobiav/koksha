//! What a 16 kHz microphone (a Bluetooth headset) has lost above 8 kHz, drawn by BBWENet from Opus 1.6
//! (BSD). Only its highs are added, 1.5 ms late; the voice below stays as it is.

use crate::listen::HOP;

/// Low pass before 48 → 16 kHz.
const LOW: [f32; 47] = [
    -0.00086, 0.000127, 0.00131, 0.001627, 0.000129, -0.00262, -0.00395, -0.001136, 0.004926,
    0.008581, 0.003916, -0.007927, -0.016507, -0.010081, 0.01114, 0.029733, 0.023037, -0.013995,
    -0.055131, -0.055159, 0.015961, 0.142869, 0.265727, 0.316564, 0.265727, 0.142869, 0.015961,
    -0.055159, -0.055131, -0.013995, 0.023037, 0.029733, 0.01114, -0.010081, -0.016507, -0.007927,
    0.003916, 0.008581, 0.004926, -0.001136, -0.00395, -0.00262, 0.000129, 0.001627, 0.00131,
    0.000127, -0.00086,
];
/// High pass at 7.7 kHz: b0, b1, b2, a1, a2.
const HIGH: [[f32; 5]; 3] = [
    [0.1274026, -0.2548052, 0.1274026, -0.587_386_7, 0.10076978],
    [1.0, -2.0, 1.0, -0.66784465, 0.251_548_9],
    [1.0, -2.0, 1.0, -0.875_574_2, 0.64083653],
];

pub struct Wide {
    past: [f32; LOW.len() - 1 + HOP],
    high: [[f32; 2]; HIGH.len()],
    /// How much of the highs is heard now: they come and go smoothly.
    part: f32,
}

impl Default for Wide {
    fn default() -> Self {
        Self {
            past: [0.0; LOW.len() - 1 + HOP],
            high: [[0.0; 2]; HIGH.len()],
            part: 0.0,
        }
    }
}

impl Wide {
    /// `on`: the microphone gives nothing above 8 kHz. `net`: 10 ms at 16 kHz to 10 ms at 48 kHz.
    pub fn next(
        &mut self,
        piece: &mut [f32; HOP],
        on: bool,
        net: &mut dyn FnMut(&[i16; HOP / 3]) -> [i16; HOP],
    ) {
        self.past.copy_within(HOP.., 0);
        self.past[LOW.len() - 1..].copy_from_slice(piece);
        if !on && self.part < 0.001 {
            return;
        }
        let to = if on { 1.0 } else { 0.0 };
        let narrow: [i16; HOP / 3] = std::array::from_fn(|i| {
            let v: f32 = LOW
                .iter()
                .zip(&self.past[3 * i..])
                .map(|(l, x)| l * x)
                .sum();
            (v.clamp(-1.0, 1.0) * 32_767.0) as i16
        });
        for (x, wide) in piece.iter_mut().zip(net(&narrow)) {
            let mut v = f32::from(wide) / 32_767.0;
            for ([b0, b1, b2, a1, a2], m) in HIGH.iter().zip(&mut self.high) {
                let y = b0 * v + m[0];
                *m = [b1 * v - a1 * y + m[1], b2 * v - a2 * y];
                v = y;
            }
            self.part += (to - self.part) * 0.0002;
            *x += v * self.part;
        }
    }
}
