//! Tells where a voice is, without a neural network. It knows how loud the constant noise is at
//! every frequency (the lowest volume there over the last second); a voice is what rises above it
//! at many frequencies and lasts. The volume is measured only there.
//!
//! The noise is found by minima controlled averaging (I. Cohen, 2001–2003).

use std::f32::consts::PI;
use std::sync::Arc;

use realfft::num_complex::Complex32;
use realfft::{RealFftPlanner, RealToComplex};

/// 10 ms at 48 kHz; the window is twice as long.
pub const HOP: usize = 480;
const SIZE: usize = HOP * 2;
pub const BINS: usize = HOP + 1;
/// The lowest volume is looked for in this many parts of this many pieces (1.2 s).
const PARTS: usize = 8;
const PART: usize = 15;
/// The minimum is lower than the average by this much, and the noise found with it by this much.
const BIAS: f32 = 1.66;
const LOW: f32 = 1.35;
/// From here on a piece has a voice (see [`Mask::voice`]).
const VOICE: f32 = 0.05;

type Bins = [Complex32; BINS];

/// Sound to frequencies.
struct Ear {
    fft: Arc<dyn RealToComplex<f32>>,
    window: Vec<f32>,
    past: Vec<f32>,
}

impl Ear {
    fn new() -> Self {
        Self {
            fft: RealFftPlanner::new().plan_fft_forward(SIZE),
            window: window(),
            past: vec![0.0; HOP],
        }
    }

    fn hear(&mut self, piece: &[f32; HOP]) -> Bins {
        let mut frame: Vec<f32> = self.past.iter().chain(piece).copied().collect();
        self.past.copy_from_slice(piece);
        frame
            .iter_mut()
            .zip(&self.window)
            .for_each(|(s, w)| *s *= w);
        let mut out = [Complex32::default(); BINS];
        let _ = self.fft.process(&mut frame, &mut out);
        out
    }
}

/// The square root of the Hann window.
fn window() -> Vec<f32> {
    (0..SIZE)
        .map(|i| (PI * i as f32 / SIZE as f32).sin())
        .collect()
}

/// What is louder than the constant noise.
struct Mask {
    smooth: Vec<f32>,
    lowest: Vec<f32>,
    part: Vec<f32>,
    parts: Vec<Vec<f32>>,
    count: usize,
    noise: Vec<f32>,
    /// Voice against noise: by the last piece, and averaged.
    before: Vec<f32>,
    ratio: Vec<f32>,
    pieces: usize,
    /// The part of frequencies where something is louder than the noise, 0…1.
    voice: f32,
    /// The same for "s", above the voice.
    hiss: f32,
}

impl Mask {
    fn new() -> Self {
        Self {
            smooth: vec![0.0; BINS],
            lowest: vec![f32::MAX; BINS],
            part: vec![f32::MAX; BINS],
            parts: Vec::new(),
            count: 0,
            noise: vec![1e-9; BINS],
            before: vec![1.0; BINS],
            ratio: vec![0.0; BINS],
            pieces: 0,
            voice: 0.0,
            hiss: 0.0,
        }
    }

    /// The volume before the suppressor has been changed: what is known changes with it.
    fn scale(&mut self, by: f32) {
        let by = by * by;
        let all = self.parts.iter_mut().flatten();
        for v in [
            &mut self.smooth,
            &mut self.lowest,
            &mut self.part,
            &mut self.noise,
        ]
        .into_iter()
        .flatten()
        .chain(all)
        {
            *v *= by;
        }
    }

    fn listen(&mut self, power: &[f32]) {
        self.pieces += 1;
        // Silence of a program or of the first moment is not the noise of the room.
        if power.iter().sum::<f32>() < 1e-9 {
            self.pieces -= 1;
            return;
        }
        let first = self.pieces == 1;
        for k in 0..BINS {
            let near =
                (power[k.saturating_sub(1)] + 2.0 * power[k] + power[(k + 1).min(BINS - 1)]) / 4.0;
            self.smooth[k] = if first {
                near
            } else {
                0.8 * self.smooth[k] + 0.2 * near
            };
            self.part[k] = self.part[k].min(self.smooth[k]);
            self.lowest[k] = self.lowest[k].min(self.smooth[k]);
        }
        self.count += 1;
        if self.count == PART {
            self.count = 0;
            self.parts
                .push(std::mem::replace(&mut self.part, self.smooth.clone()));
            if self.parts.len() > PARTS {
                self.parts.remove(0);
            }
            for k in 0..BINS {
                self.lowest[k] = self
                    .parts
                    .iter()
                    .map(|p| p[k])
                    .fold(self.smooth[k], f32::min);
            }
        }
        for k in 0..BINS {
            let base = BIAS * self.lowest[k] + 1e-12;
            let (now, usual) = (power[k] / base, self.smooth[k] / base);
            // How likely it is only noise here.
            let quiet = if usual > 1.67 || now > 4.6 {
                0.0
            } else if now <= 1.0 {
                1.0
            } else {
                (4.6 - now) / 3.6
            };
            let keep = if self.pieces < 12 {
                1.0 - 1.0 / self.pieces as f32
            } else {
                1.0 - 0.12 * quiet
            };
            self.noise[k] = keep * self.noise[k] + (1.0 - keep) * power[k];
            // Never far above the lowest volume: a long vowel is not noise.
            self.noise[k] = self.noise[k].min(base * 3.0).max(1e-12);
        }
    }

    fn hear(&mut self, power: &[f32]) {
        self.listen(power);
        let mut prior = vec![0.0; BINS];
        for k in 0..BINS {
            let now = (power[k] / (LOW * self.noise[k])).min(1e4);
            let fresh = (now - 1.0).max(0.0);
            // The start of a word is believed at once, the noise jumps are averaged out.
            let memory = if fresh > 8.0 * (self.before[k] + 0.3) {
                0.6
            } else {
                0.94
            };
            prior[k] = (memory * self.before[k] + (1.0 - memory) * fresh).max(0.003);
            self.ratio[k] = 0.6 * self.ratio[k] + 0.4 * prior[k];
        }
        // Voices take neighbouring frequencies, random jumps of noise do not.
        let mean = |side: usize, k: usize| {
            let (a, b) = (k.saturating_sub(side), (k + side + 1).min(BINS));
            self.ratio[a..b].iter().sum::<f32>() / (b - a) as f32
        };
        // How much of 200…6000 Hz is clearly louder than the noise. Noise alone gives 1–3 %.
        self.voice = (4..120).filter(|k| mean(1, *k) > 2.0).count() as f32 / 116.0;
        self.hiss = (120..280).filter(|k| mean(3, *k) > 1.5).count() as f32 / 160.0;
        for k in 0..BINS {
            let now = (power[k] / (LOW * self.noise[k])).min(1e4);
            let v = now * prior[k] / (1.0 + prior[k]);
            let voice = (prior[k] / (1.0 + prior[k]) * (0.5 * e1(v)).exp()).min(1.0);
            self.before[k] = voice * voice * now;
        }
    }
}

/// The exponential integral.
fn e1(x: f32) -> f32 {
    let x = x.max(1e-4);
    if x < 1.0 {
        -x.ln() - std::f32::consts::EULER_GAMMA + x - x * x / 4.0 + x * x * x / 18.0
            - x.powi(4) / 96.0
    } else {
        (-x).exp() / x * (x * x + 2.334_733 * x + 0.250_621) / (x * x + 3.330_657 * x + 1.681_534)
    }
}

fn power(bins: &Bins) -> Vec<f32> {
    bins.iter().map(|c| c.norm_sqr() / SIZE as f32).collect()
}

/// Hears a voice in the newest sound, before a late network gives it.
pub struct Listener {
    ear: Ear,
    mask: Mask,
    late: u32,
    in_a_row: u32,
    /// Pieces since a voice was heard, counted down.
    hold: u32,
}

impl Listener {
    /// A click is shorter than this many pieces.
    const IN_A_ROW: u32 = 3;
    const HOLD: u32 = 22;

    pub fn new(late: usize) -> Self {
        Self {
            ear: Ear::new(),
            mask: Mask::new(),
            late: late as u32,
            in_a_row: 0,
            hold: 0,
        }
    }

    pub fn hear(&mut self, piece: &[f32; HOP]) {
        let bins = self.ear.hear(piece);
        self.mask.hear(&power(&bins));
        // In the first moments the noise is not known well.
        let early = 1.0 - (self.mask.pieces as f32 / 150.0).min(1.0);
        self.in_a_row = if self.mask.voice > VOICE * (1.0 + 2.0 * early) {
            self.in_a_row + 1
        } else {
            0
        };
        self.hold = if self.in_a_row >= Self::IN_A_ROW {
            Self::HOLD + self.late
        } else {
            self.hold.saturating_sub(1)
        };
    }

    /// The volume before the listener has been changed.
    pub fn scale(&mut self, by: f32) {
        self.mask.scale(by);
    }

    /// The power of the noise at every frequency, as `Spectrum` counts it.
    pub fn noise(&self) -> Vec<f32> {
        let by = LOW * SIZE as f32;
        self.mask.noise.iter().map(|n| n * by).collect()
    }

    /// Start with the noise known from the last time.
    pub fn remember(&mut self, noise: &[f32]) {
        let by = LOW * SIZE as f32;
        for k in 0..BINS.min(noise.len()) {
            self.mask.noise[k] = (noise[k] / by).max(1e-12);
            self.mask.smooth[k] = self.mask.noise[k];
            self.mask.lowest[k] = self.mask.noise[k] / BIAS;
            self.mask.part[k] = self.mask.lowest[k];
        }
        self.mask.pieces = 150;
    }

    /// The part of frequencies that are louder than the background in the last piece, 0…1.
    pub fn share(&self) -> f32 {
        self.mask.voice.max(self.mask.hiss)
    }

    /// A voice was heard a moment ago.
    pub fn voice(&self) -> bool {
        self.hold > 0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn noise_alone_is_not_a_voice() {
        let mut seed = 1u32;
        let mut own = Listener::new(0);
        let mut heard = Vec::new();
        for i in 0..1_500 {
            // Then the noise gets louder: a fan has been turned on.
            let level = if i < 800 { 0.01 } else { 0.03 };
            let piece: [f32; HOP] = std::array::from_fn(|_| {
                seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
                ((seed >> 8) as f32 / (1 << 24) as f32 * 2.0 - 1.0) * level
            });

            own.hear(&piece);
            if own.mask.voice > VOICE {
                heard.push(i);
            }
        }

        assert!(
            heard.iter().all(|i| *i < 160 || (800..1_000).contains(i)),
            "{heard:?}"
        );
    }
}
