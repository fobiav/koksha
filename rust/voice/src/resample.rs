//! Changes the rate of a sound stream. The neural network knows only 48 kHz, and a Bluetooth headset
//! gives 16: without this the cleaning would silently do nothing there.

use std::f32::consts::PI;

/// Length of the filter on each side, in samples of the slower rate.
const SIDE: usize = 16;

pub struct Resampler {
    up: usize,
    down: usize,
    /// One short filter for every place between two samples.
    phases: Vec<Vec<f32>>,
    /// The last samples, the newest at the end.
    past: Vec<f32>,
    /// Where the next output sample is, in steps of `1 / up` of an input sample.
    at: usize,
}

fn common(a: usize, b: usize) -> usize {
    if b == 0 { a } else { common(b, a % b) }
}

impl Resampler {
    pub fn new(from: u32, to: u32) -> Self {
        let (from, to) = (from as usize, to as usize);
        let c = common(from, to);
        let (up, down) = (to / c, from / c);
        // In input samples; when slowing down the filter gets longer and lower.
        let cut = (to as f32 / from as f32).min(1.0);
        let side = (SIDE as f32 / cut).ceil() as usize;
        let taps = side * 2;
        let phases = (0..up)
            .map(|p| {
                let mut f: Vec<f32> = (0..taps)
                    .map(|i| {
                        // Distance from this input sample to the output one.
                        let x = i as f32 - side as f32 + 1.0 - p as f32 / up as f32;
                        let edge = x / side as f32;
                        if edge.abs() >= 1.0 {
                            return 0.0;
                        }
                        let y = PI * x * cut * 0.94;
                        let sinc = if y.abs() < 1e-6 { 1.0 } else { y.sin() / y };
                        sinc * (0.42 + 0.5 * (PI * edge).cos() + 0.08 * (2.0 * PI * edge).cos())
                    })
                    .collect();
                let sum: f32 = f.iter().sum();
                f.iter_mut().for_each(|v| *v /= sum);
                f
            })
            .collect();
        Self {
            up,
            down,
            phases,
            past: vec![0.0; taps],
            at: 0,
        }
    }

    pub fn same(&self) -> bool {
        self.up == self.down
    }

    /// How much later the sound comes out, in input samples.
    pub fn delay(&self) -> f32 {
        if self.same() {
            0.0
        } else {
            (self.past.len() / 2) as f32
        }
    }

    pub fn push(&mut self, samples: &[f32], out: &mut impl Extend<f32>) {
        if self.same() {
            out.extend(samples.iter().copied());
            return;
        }
        for s in samples {
            self.past.rotate_left(1);
            if let Some(last) = self.past.last_mut() {
                *last = *s;
            }
            while self.at < self.up {
                let f = &self.phases[self.at];
                out.extend([self.past.iter().zip(f).map(|(a, b)| a * b).sum::<f32>()]);
                self.at += self.down;
            }
            self.at -= self.up;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_tone_survives_there_and_back() {
        for rate in [8_000u32, 16_000, 32_000, 44_100] {
            let source: Vec<f32> = (0..rate)
                .map(|i| 0.5 * (2.0 * PI * 1_000.0 * i as f32 / rate as f32).sin())
                .collect();
            let (mut fast, mut back) = (Vec::new(), Vec::new());
            let mut up = Resampler::new(rate, 48_000);
            let mut down = Resampler::new(48_000, rate);
            up.push(&source, &mut fast);
            down.push(&fast, &mut back);
            assert!(fast.len().abs_diff(48_000) <= 1, "{rate}: {}", fast.len());
            let half = rate as usize / 2;
            let power = back[half..].iter().map(|s| s * s).sum::<f32>() / half as f32;
            assert!((power - 0.125).abs() < 0.003, "{rate}: {power}");
        }
    }
}
