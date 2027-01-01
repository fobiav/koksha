//! Noise removal by a recorded sample: how loud the constant noise of a room (a fan, hum) is at
//! every frequency is measured in silence, and then exactly that much is taken out of the sound.

use std::f32::consts::PI;

use super::spectrum::fourier;

/// How many frequencies a sample has: every [`STEP`] Hz from 0 to 24 kHz.
pub const NOISE_POINTS: usize = 513;
const STEP: f32 = 24_000.0 / (NOISE_POINTS - 1) as f32;
/// How long the noise is listened to, seconds, and what is skipped at the start (the click on the
/// button).
const LEARN: f32 = 3.0;
const SKIP: f32 = 0.5;
/// The noise is taken a little louder than measured: it is never perfectly even.
const MARGIN: f32 = 1.6;
/// How much the previous moment weighs in the guess of the voice: without it single frequencies
/// jump and the rest of the noise "sings".
const MEMORY: f32 = 0.96;

/// What to remove.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Noise {
    /// Loudness of the noise by frequency, dB (power per Hz, 0 dB is full scale).
    pub sample: [f32; NOISE_POINTS],
    /// The noise gets quieter by this much, dB.
    pub reduce_db: f32,
}

/// Frequencies of a sample, Hz.
pub fn frequencies() -> [f32; NOISE_POINTS] {
    std::array::from_fn(|i| i as f32 * STEP)
}

/// About 21 ms: a power of two for the transform.
fn frame_size(rate: f32) -> usize {
    ((rate / 48_000.0 * 1_024.0) as usize)
        .next_power_of_two()
        .clamp(128, 4_096)
}

/// The square root of the Hann window: applied before and after, together it is smooth.
fn window(size: usize) -> Vec<f32> {
    (0..size)
        .map(|i| (PI * i as f32 / size as f32).sin())
        .collect()
}

/// From the square of the transform to power per Hz (the squares of the window add up to half its
/// size).
fn density(size: usize, rate: f32) -> f32 {
    2.0 / (size as f32 * rate)
}

/// Removes the noise from one sound stream; the sound comes out one frame (21 ms) later.
#[derive(Debug, Clone)]
pub struct Remover {
    rate: f32,
    window: Vec<f32>,
    /// The last frame of the source, the sound being put together, and what is ready.
    input: Vec<f32>,
    output: Vec<f32>,
    ready: Vec<f32>,
    /// How many samples of the current step are collected.
    filled: usize,
    /// The last sample and its power in the units of the transform.
    noise: Option<Noise>,
    power: Vec<f32>,
    /// The guess of the voice at the previous step, relative to the noise.
    voice: Vec<f32>,
}

impl Remover {
    pub fn new(rate: f32) -> Self {
        let size = frame_size(rate);
        Self {
            rate,
            window: window(size),
            input: vec![0.0; size],
            output: vec![0.0; size],
            ready: vec![0.0; size / 4],
            filled: 0,
            noise: None,
            power: vec![0.0; size / 2 + 1],
            voice: vec![0.0; size / 2 + 1],
        }
    }

    /// How much later the sound comes out, seconds.
    pub fn delay(rate: f32) -> f32 {
        frame_size(rate) as f32 / rate
    }

    pub fn process(&mut self, samples: &mut [f32], noise: Option<Noise>) {
        let Some(noise) = noise else {
            if self.noise.is_some() {
                *self = Self::new(self.rate);
            }
            return;
        };
        if self.noise.is_none_or(|n| n != noise) {
            self.tune(&noise);
            self.noise = Some(noise);
        }
        let floor = super::dsp::from_db(-noise.reduce_db.max(0.0));
        let hop = self.ready.len();
        let start = self.input.len() - hop;
        for s in samples {
            self.input[start + self.filled] = *s;
            *s = self.ready[self.filled];
            self.filled += 1;
            if self.filled == hop {
                self.filled = 0;
                self.frame(floor);
            }
        }
    }

    /// The sample at the frequencies of this stream.
    fn tune(&mut self, noise: &Noise) {
        let size = self.input.len();
        let scale = density(size, self.rate);
        for (i, to) in self.power.iter_mut().enumerate() {
            let at = (i as f32 * self.rate / size as f32 / STEP).min((NOISE_POINTS - 1) as f32);
            let left = at as usize;
            let right = (left + 1).min(NOISE_POINTS - 1);
            let db = noise.sample[left] + (noise.sample[right] - noise.sample[left]) * at.fract();
            *to = (10f32.powf(db / 10.0) * MARGIN / scale).max(1e-12);
        }
    }

    fn frame(&mut self, floor: f32) {
        let (size, hop) = (self.input.len(), self.ready.len());
        let mut re: Vec<f32> = self
            .input
            .iter()
            .zip(&self.window)
            .map(|(s, w)| s * w)
            .collect();
        let mut im = vec![0.0; size];
        fourier(&mut re, &mut im);
        for i in 0..=size / 2 {
            // How much louder than the noise it is now, and how much of that is voice.
            let now = (re[i] * re[i] + im[i] * im[i]) / self.power[i];
            let voice = MEMORY * self.voice[i] + (1.0 - MEMORY) * (now - 1.0).max(0.0);
            let gain = voice / (1.0 + voice);
            self.voice[i] = gain * gain * now;
            let gain = gain.max(floor);
            re[i] *= gain;
            im[i] *= gain;
            if i > 0 && i < size / 2 {
                re[size - i] *= gain;
                im[size - i] *= gain;
            }
        }
        // Back to sound: the same transform with the parts swapped.
        fourier(&mut im, &mut re);
        // Every place is covered by four windows, their squares add up to two.
        let scale = 0.5 / size as f32;
        for ((to, s), w) in self.output.iter_mut().zip(&re).zip(&self.window) {
            *to += s * w * scale;
        }
        self.ready.copy_from_slice(&self.output[..hop]);
        self.output.copy_within(hop.., 0);
        self.output[size - hop..].fill(0.0);
        self.input.copy_within(hop.., 0);
    }
}

/// Listens to silence and makes a sample.
#[derive(Debug)]
pub struct Learner {
    rate: f32,
    sound: Vec<f32>,
}

impl Learner {
    pub fn new(rate: f32) -> Self {
        Self {
            rate,
            sound: Vec::new(),
        }
    }

    pub fn push(&mut self, samples: &[f32]) {
        if !self.done() {
            self.sound.extend_from_slice(samples);
        }
    }

    pub fn done(&self) -> bool {
        self.sound.len() as f32 >= self.rate * (SKIP + LEARN)
    }

    /// `None` if nothing was heard: the microphone is off or muted.
    pub fn sample(&self) -> Option<[f32; NOISE_POINTS]> {
        let sound = self.sound.get((self.rate * SKIP) as usize..)?;
        if sound.iter().all(|s| s.abs() < 1e-7) {
            return None;
        }
        let size = frame_size(self.rate);
        let window = window(size);
        let scale = density(size, self.rate);
        let mut heard = vec![Vec::new(); size / 2 + 1];
        for start in (0..sound.len().saturating_sub(size - 1)).step_by(size / 2) {
            let mut re: Vec<f32> = sound[start..start + size]
                .iter()
                .zip(&window)
                .map(|(s, w)| s * w)
                .collect();
            let mut im = vec![0.0; size];
            fourier(&mut re, &mut im);
            for (i, to) in heard.iter_mut().enumerate() {
                to.push((re[i] * re[i] + im[i] * im[i]) * scale);
            }
        }
        if heard[0].is_empty() {
            return None;
        }
        // The middle value, not the average: a cough or a click does not spoil the sample. For
        // noise the average is higher than the middle by ln 2.
        let levels: Vec<f32> = heard
            .iter_mut()
            .map(|all| {
                all.sort_unstable_by(f32::total_cmp);
                10.0 * (all[all.len() / 2] / std::f32::consts::LN_2)
                    .max(1e-16)
                    .log10()
            })
            .collect();
        Some(std::array::from_fn(|i| {
            let at = i as f32 * STEP * size as f32 / self.rate;
            levels[(at.round() as usize).min(levels.len() - 1)]
        }))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Even noise with a hum, always the same.
    fn noise(count: usize, seed: u32) -> Vec<f32> {
        let mut x = seed;
        (0..count)
            .map(|i| {
                x ^= x << 13;
                x ^= x >> 17;
                x ^= x << 5;
                let white = x as f32 / u32::MAX as f32 * 2.0 - 1.0;
                0.01 * white + 0.01 * (2.0 * PI * 150.0 * i as f32 / 48_000.0).sin()
            })
            .collect()
    }

    fn tone(count: usize, level: f32) -> Vec<f32> {
        (0..count)
            .map(|i| level * (2.0 * PI * 1_000.0 * i as f32 / 48_000.0).sin())
            .collect()
    }

    fn db(s: &[f32]) -> f32 {
        10.0 * (s.iter().map(|v| v * v).sum::<f32>() / s.len() as f32).log10()
    }

    fn learned(click: bool) -> Noise {
        let mut l = Learner::new(48_000.0);
        let mut sound = noise(48_000 * 4, 7);
        if click {
            for s in &mut sound[96_000..98_000] {
                *s += 0.5;
            }
        }
        for part in sound.chunks(480) {
            l.push(part);
        }
        assert!(l.done());
        Noise {
            sample: l.sample().unwrap_or([0.0; NOISE_POINTS]),
            reduce_db: 24.0,
        }
    }

    fn run(mut sound: Vec<f32>, noise: Option<Noise>, chunk: usize) -> Vec<f32> {
        let mut r = Remover::new(48_000.0);
        for part in sound.chunks_mut(chunk) {
            r.process(part, noise);
        }
        sound
    }

    #[test]
    fn recorded_noise_goes_away_and_voice_stays() {
        let sample = learned(false);
        let source = noise(96_000, 99);
        let quiet = run(source.clone(), Some(sample), 480);
        let cut = db(&source[48_000..]) - db(&quiet[48_000..]);
        assert!(cut > 18.0, "{cut}");

        let voice = tone(96_000, 0.1);
        let mixed = voice.iter().zip(&source).map(|(a, b)| a + b).collect();
        let out = run(mixed, Some(sample), 480);
        // The sound is one frame late.
        let rest: Vec<f32> = out[48_000..]
            .iter()
            .zip(&voice[48_000 - 1_024..])
            .map(|(a, b)| a - b)
            .collect();
        assert!((db(&out[48_000..]) - db(&voice)).abs() < 0.3);
        assert!(db(&rest) < db(&voice) - 25.0, "{}", db(&rest) - db(&voice));
    }

    #[test]
    fn click_does_not_spoil_the_sample() {
        let (clean, clicked) = (learned(false), learned(true));
        let far = clean
            .sample
            .iter()
            .zip(&clicked.sample)
            .map(|(a, b)| (a - b).abs())
            .sum::<f32>();
        assert!(far / (NOISE_POINTS as f32) < 1.0);
    }

    #[test]
    fn off_changes_nothing_and_chunks_do_not_matter() {
        let source = noise(9_600, 3);
        assert_eq!(run(source.clone(), None, 480), source);
        let sample = Some(learned(false));
        assert_eq!(run(source.clone(), sample, 480), run(source, sample, 333));
    }

    #[test]
    fn silence_gives_no_sample_and_other_rates_work() {
        let mut l = Learner::new(48_000.0);
        l.push(&vec![0.0; 48_000 * 4]);
        assert!(l.sample().is_none());
        // The same noise at 16 kHz: the sample of 48 kHz fits, power per Hz is the same.
        let sample = learned(false);
        let level = 0.01 * (16_000f32 / 48_000.0).sqrt();
        let source: Vec<f32> = noise(32_000, 5)
            .iter()
            .enumerate()
            .map(|(i, n)| {
                (n - 0.01 * (2.0 * PI * 150.0 * i as f32 / 48_000.0).sin()) / 0.01 * level
            })
            .collect();
        let mut out = source.clone();
        let mut r = Remover::new(16_000.0);
        for part in out.chunks_mut(160) {
            r.process(part, Some(sample));
        }
        assert!(db(&source[16_000..]) - db(&out[16_000..]) > 15.0);
    }
}
