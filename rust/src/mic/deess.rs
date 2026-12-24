//! De-esser: "s" and "sh" get softer when they stick out of the voice. It compares the hiss with
//! the whole sound, so the volume of the microphone does not matter, and adds no delay.

use std::f32::consts::PI;

use super::dsp::{EQ_MAX, from_db, to_db};
use super::filter::{Filters, LowCut};

/// The hiss is above `hz`; it gets quieter by up to `reduce_db`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DeEss {
    pub hz: f32,
    pub reduce_db: f32,
}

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
    rate: f32,
    hz: f32,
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
        Self {
            low: 1.0,
            rate,
            hz: 0.0,
            attack: step(ATTACK),
            release: step(RELEASE),
            lows: [0.0; 2],
            only_hiss: Filters::new(rate),
            heard: Vec::new(),
            hiss: 0.0,
            all: 0.0,
        }
    }

    fn above(&mut self, hz: f32) {
        if hz == self.hz {
            return;
        }
        self.hz = hz;
        self.low = 1.0 - (-2.0 * PI * hz / self.rate).exp();
        self.only_hiss
            .set(Some(LowCut { hz, slope: 24 }), &[None; EQ_MAX]);
    }

    /// Returns the strongest attenuation, dB (0 or less).
    pub fn process(&mut self, samples: &mut [f32], settings: Option<DeEss>) -> f32 {
        let Some(settings) = settings else {
            return 0.0;
        };
        self.above(settings.hz.clamp(2_000.0, self.rate / 2.5));
        let most = settings.reduce_db.clamp(0.0, 24.0);
        // In a vowel the hiss is 20 dB below the whole sound, in "s" it is nearly all of it.
        let allowed = -2.0 - most * 0.6;
        let mut strongest = 0.0f32;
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
                let change = -(over * 1.5).min(most);
                strongest = strongest.min(change);
                *s = self.lows[1] + hiss * from_db(change);
            }
        }
        strongest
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
    fn change(hz: f32, level: f32, reduce_db: f32) -> f32 {
        let mut s: Vec<f32> = (0..24_000)
            .map(|i| level * (2.0 * PI * hz * i as f32 / RATE).sin())
            .collect();
        DeEsser::new(RATE).process(
            &mut s,
            Some(DeEss {
                hz: 5_000.0,
                reduce_db,
            }),
        );
        to_db(s[12_000..].iter().fold(0.0f32, |m, v| m.max(v.abs())) / level)
    }

    #[test]
    fn only_the_hiss_gets_softer_at_any_volume() {
        for level in [0.02, 0.5] {
            assert!(change(300.0, level, 13.0).abs() < 0.1);
            assert!(change(1_500.0, level, 13.0).abs() < 0.1);
            assert!(change(8_000.0, level, 9.0) < -3.0);
            assert!(change(8_000.0, level, 13.0) < change(8_000.0, level, 6.0) - 1.0);
        }
    }

    #[test]
    fn off_changes_nothing() {
        let mut s = [0.3, -0.2, 0.1];
        assert_eq!(DeEsser::new(RATE).process(&mut s, None), 0.0);
        assert_eq!(s, [0.3, -0.2, 0.1]);
    }
}
