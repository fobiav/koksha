//! The microphone sound by frequency, for the equalizer.

use std::f32::consts::PI;

/// How many frequencies are shown and their limits, Hz: equal steps of pitch.
const POINTS: usize = 96;
const RANGE: (f32, f32) = (20.0, 20_000.0);
/// How much sound is looked at: 85 ms, enough to tell 50 Hz hum from 100 Hz.
const SIZE: usize = 4_096;
/// Quieter than this is silence, dB.
const FLOOR: f32 = -120.0;

/// Volume by frequency, dB (0 is a tone of full volume): before and after the processing.
#[derive(Debug, Clone, Default)]
pub struct Spectrum {
    pub before: Vec<f32>,
    pub after: Vec<f32>,
}

/// Which frequencies the numbers of a [`Spectrum`] stand for, Hz.
pub fn frequencies() -> [f32; POINTS] {
    std::array::from_fn(|i| hz(i as f32))
}

fn hz(place: f32) -> f32 {
    RANGE.0 * (RANGE.1 / RANGE.0).powf(place / (POINTS - 1) as f32)
}

/// The last [`SIZE`] samples in a ring.
#[derive(Debug, Clone)]
pub struct Tail {
    ring: [f32; SIZE],
    next: usize,
}

impl Tail {
    const fn new() -> Self {
        Self {
            ring: [0.0; SIZE],
            next: 0,
        }
    }

    pub fn push(&mut self, samples: &[f32]) {
        for s in samples {
            self.ring[self.next] = *s;
            self.next = (self.next + 1) % SIZE;
        }
    }

    fn spectrum(&self, rate: f32) -> Vec<f32> {
        let mut re = [0.0; SIZE];
        let mut im = [0.0; SIZE];
        for (i, to) in re.iter_mut().enumerate() {
            // Smooth edges (the Hann window): otherwise a tone smears over the whole picture.
            let window = 0.5 - 0.5 * (2.0 * PI * i as f32 / SIZE as f32).cos();
            *to = self.ring[(self.next + i) % SIZE] * window;
        }
        fourier(&mut re, &mut im);
        let level = |bin: usize| {
            let bin = bin.min(SIZE / 2);
            re[bin].hypot(im[bin]) * 4.0 / SIZE as f32
        };
        (0..POINTS)
            .map(|i| {
                let bin = |place: f32| hz(place) * SIZE as f32 / rate;
                let (from, to) = (bin(i as f32 - 0.5), bin(i as f32 + 0.5));
                let (first, last) = (from.ceil() as usize, to.floor() as usize);
                let value = if first <= last {
                    (first..=last).map(level).fold(0.0, f32::max)
                } else {
                    // Low frequencies are closer together than the measured ones.
                    let at = bin(i as f32);
                    let left = at.floor();
                    let part = at - left;
                    level(left as usize) * (1.0 - part) + level(left as usize + 1) * part
                };
                (20.0 * value.max(1e-6).log10()).max(FLOOR)
            })
            .collect()
    }
}

/// Sound before and after the processing.
#[derive(Debug, Clone)]
pub struct Analyzer {
    pub before: Tail,
    pub after: Tail,
}

impl Analyzer {
    pub const fn new() -> Self {
        Self {
            before: Tail::new(),
            after: Tail::new(),
        }
    }

    pub fn clear(&mut self) {
        *self = Self::new();
    }

    pub fn spectrum(&self, rate: f32) -> Spectrum {
        Spectrum {
            before: self.before.spectrum(rate),
            after: self.after.spectrum(rate),
        }
    }
}

/// Fast Fourier transform in place
/// (the size is a power of two).
pub fn fourier(re: &mut [f32], im: &mut [f32]) {
    let size = re.len();
    let bits = size.trailing_zeros();
    for i in 0..size {
        let j = i.reverse_bits() >> (usize::BITS - bits);
        if i < j {
            re.swap(i, j);
            im.swap(i, j);
        }
    }
    let mut half = 1;
    while half < size {
        for k in 0..half {
            let (sin, cos) = (-PI * k as f32 / half as f32).sin_cos();
            for a in (k..size).step_by(half * 2) {
                let b = a + half;
                let (x, y) = (re[b] * cos - im[b] * sin, re[b] * sin + im[b] * cos);
                (re[b], im[b]) = (re[a] - x, im[a] - y);
                re[a] += x;
                im[a] += y;
            }
        }
        half *= 2;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tone_is_seen_at_its_frequency_and_volume() {
        let hz = frequencies();
        assert!((hz[0] - 20.0).abs() < 0.01 && (hz[POINTS - 1] - 20_000.0).abs() < 1.0);
        for tone in [50.0, 440.0, 7_000.0] {
            let mut tail = Tail::new();
            let sound: Vec<f32> = (0..10_000)
                .map(|i| 0.1 * (2.0 * PI * tone * i as f32 / 48_000.0).sin())
                .collect();
            tail.push(&sound);
            let s = tail.spectrum(48_000.0);
            let top = (1..POINTS).fold(0, |t, i| if s[i] > s[t] { i } else { t });
            assert!((hz[top] / tone - 1.0).abs() < 0.12, "{tone}: {}", hz[top]);
            assert!((s[top] + 20.0).abs() < 2.0, "{tone}: {}", s[top]);
            // Two octaves away it is quiet.
            let far = hz.iter().position(|h| *h > tone * 4.0 || *h > 19_000.0);
            assert!(far.is_some_and(|far| s[far] < -60.0) || tone < 100.0);
        }
        assert!(Tail::new().spectrum(48_000.0).iter().all(|v| *v <= -119.0));
    }
}
