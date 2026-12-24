//! De-esser: "s" and "sh" get softer when they stick out of the voice. It compares the hiss with
//! the whole sound, so the volume of the microphone does not matter, and adds no delay.

use std::f32::consts::PI;

use super::dsp::{EQ_MAX, from_db, to_db};
use super::filter::{Filters, LowCut};

/// The hiss is above this frequency, Hz.
const HISS: f32 = 5_000.0;
/// How fast it is noticed and let go, seconds.
const ATTACK: f32 = 0.001;
const RELEASE: f32 = 0.05;
/// Quieter than this there is nothing to soften, dB.
const QUIET: f32 = -50.0;

/// State of one sound stream.
#[derive(Debug, Clone)]
pub struct DeEsser {
    /// How much of the way the low part goes per sample.
    low: f32,
    attack: f32,
    release: f32,
    lows: [f32; 2],
    /// Leaves only the hiss: a sharper filter than the split, vowels must not get in.
    only_hiss: Filters,
    heard: Vec<f32>,
    hiss: f32,
    all: f32,
}

impl DeEsser {
    pub fn new(rate: f32) -> Self {
        let step = |seconds: f32| 1.0 - (-1.0 / (rate * seconds)).exp();
        let mut only_hiss = Filters::new(rate);
        only_hiss.set(
            Some(LowCut {
                hz: HISS,
                slope: 24,
            }),
            &[None; EQ_MAX],
        );
        Self {
            low: 1.0 - (-2.0 * PI * HISS / rate).exp(),
            attack: step(ATTACK),
            release: step(RELEASE),
            lows: [0.0; 2],
            only_hiss,
            heard: Vec::new(),
            hiss: 0.0,
            all: 0.0,
        }
    }

    /// `amount` is the strength 1…10.
    pub fn process(&mut self, samples: &mut [f32], amount: Option<f32>) {
        let Some(amount) = amount else {
            return;
        };
        let amount = amount.clamp(1.0, 10.0);
        // In a vowel the hiss is 20 dB below the whole sound, in "s" it is nearly all of it.
        let allowed = -4.0 - amount * 0.6;
        let most = 3.0 + amount;
        self.heard.clear();
        self.heard.extend_from_slice(samples);
        self.only_hiss.process(&mut self.heard);
        for (s, heard) in samples.iter_mut().zip(&self.heard) {
            self.lows[0] += self.low * (*s - self.lows[0]);
            self.lows[1] += self.low * (self.lows[0] - self.lows[1]);
            let hiss = *s - self.lows[1];
            follow(&mut self.hiss, heard.abs(), self.attack, self.release);
            follow(&mut self.all, s.abs(), self.attack, self.release);
            if self.all <= from_db(QUIET) {
                continue;
            }
            let over = to_db(self.hiss) - to_db(self.all) - allowed;
            if over > 0.0 {
                *s = self.lows[1] + hiss * from_db(-(over * 1.5).min(most));
            }
        }
    }
}

fn follow(level: &mut f32, now: f32, attack: f32, release: f32) {
    *level += (now - *level) * if now > *level { attack } else { release };
}

#[cfg(test)]
mod tests {
    use super::*;

    const RATE: f32 = 48_000.0;

    /// How a tone changes, dB.
    fn change(hz: f32, level: f32, amount: f32) -> f32 {
        let mut s: Vec<f32> = (0..24_000)
            .map(|i| level * (2.0 * PI * hz * i as f32 / RATE).sin())
            .collect();
        DeEsser::new(RATE).process(&mut s, Some(amount));
        to_db(s[12_000..].iter().fold(0.0f32, |m, v| m.max(v.abs())) / level)
    }

    #[test]
    fn only_the_hiss_gets_softer_at_any_volume() {
        for level in [0.02, 0.5] {
            assert!(change(300.0, level, 10.0).abs() < 0.1);
            assert!(change(1_500.0, level, 10.0).abs() < 0.1);
            assert!(change(8_000.0, level, 6.0) < -3.0);
            assert!(change(8_000.0, level, 10.0) < change(8_000.0, level, 3.0) - 1.0);
        }
    }

    #[test]
    fn off_changes_nothing() {
        let mut s = [0.3, -0.2, 0.1];
        DeEsser::new(RATE).process(&mut s, None);
        assert_eq!(s, [0.3, -0.2, 0.1]);
    }
}
