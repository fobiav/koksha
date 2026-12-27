//! Air of "b" and "p" that hits a microphone without a pop filter: a short burst below 100 Hz,
//! louder than the voice itself. While it lasts, the lows are cut; at other times nothing changes.

use std::f32::consts::PI;

use crate::listen::HOP;
use crate::voice::level_db;

/// Hz: the lows are cut below this while the air hits.
const CUT: f32 = 170.0;
/// Hz: the air is here.
const AIR: f32 = 100.0;
/// The air is louder than the rest of the sound by this much, dB, and louder than this at all.
const ABOVE: f32 = 1.0;
const LEAST: f32 = -48.0;

/// A second order filter.
struct Filter {
    shape: [f32; 5],
    past: [f32; 2],
}

impl Filter {
    fn new(hz: f32, high: bool) -> Self {
        let w = 2.0 * PI * hz / 48_000.0;
        let alpha = w.sin() / std::f32::consts::SQRT_2;
        let a0 = 1.0 + alpha;
        let sign = if high { -1.0 } else { 1.0 };
        let b = (1.0 - sign * w.cos()) / 2.0 / a0;
        Self {
            shape: [
                b,
                sign * 2.0 * b,
                b,
                -2.0 * w.cos() / a0,
                (1.0 - alpha) / a0,
            ],
            past: [0.0; 2],
        }
    }

    fn next(&mut self, x: f32) -> f32 {
        let [b0, b1, b2, a1, a2] = self.shape;
        let y = b0 * x + self.past[0];
        self.past = [b1 * x - a1 * y + self.past[1], b2 * x - a2 * y];
        y
    }
}

pub struct Plosive {
    air: [Filter; 2],
    rest: [Filter; 2],
    on: f32,
    /// Bursts so far.
    pub count: u32,
    before: bool,
}

impl Default for Plosive {
    fn default() -> Self {
        Self {
            air: [Filter::new(AIR, false), Filter::new(AIR, false)],
            rest: [Filter::new(CUT, true), Filter::new(CUT, true)],
            on: 0.0,
            count: 0,
            before: false,
        }
    }
}

impl Plosive {
    pub fn process(&mut self, piece: &mut [f32; HOP]) {
        let through = |f: &mut [Filter; 2], x: &[f32; HOP]| {
            let mut out = *x;
            out.iter_mut().for_each(|s| {
                let y = f[0].next(*s);
                *s = f[1].next(y);
            });
            out
        };
        let air = through(&mut self.air, piece);
        let rest = through(&mut self.rest, piece);
        let air_db = level_db(&air);
        let hit = air_db > LEAST && air_db > level_db(&rest) + ABOVE;
        self.count += u32::from(hit && !self.before);
        self.before = hit;
        let (to, step) = if hit { (1.0, 0.02) } else { (0.0, 0.000_5) };
        for (s, rest) in piece.iter_mut().zip(rest) {
            self.on += (to - self.on) * step;
            *s += (rest - *s) * self.on;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_air_goes_away_and_a_voice_stays() {
        let run = |air: f32| {
            let mut p = Plosive::default();
            let mut out = Vec::new();
            for i in 0..100 {
                let mut piece: [f32; HOP] = std::array::from_fn(|j| {
                    let t = (i * HOP + j) as f32 / 48_000.0;
                    let voice =
                        0.1 * (2.0 * PI * 220.0 * t).sin() + 0.1 * (2.0 * PI * 440.0 * t).sin();
                    let u = t - 0.5;
                    let hit = if u > 0.0 {
                        air * (2.0 * PI * 40.0 * u).sin() * (-u / 0.04).exp()
                    } else {
                        0.0
                    };
                    voice + hit
                });
                p.process(&mut piece);
                out.extend(piece);
            }
            (level_db(&out[24_000..28_000]), p.count)
        };
        let (quiet, none) = run(0.0);
        let (loud, hits) = run(0.8);
        assert_eq!(none, 0);
        assert!(hits > 0 && loud < quiet + 4.0, "{quiet} {loud} {hits}");
    }
}
