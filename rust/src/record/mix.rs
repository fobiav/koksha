//! Sound queue of a source: 48 kHz, stereo, samples −1…1.
#![cfg_attr(not(windows), allow(dead_code))]

use std::collections::VecDeque;
use std::time::Instant;

pub const RATE: u32 = 48_000;

/// No more than half a second is kept in the queue: otherwise the sound lags.
const MAX: usize = RATE as usize;

/// The stock of an even queue: pieces of 10 ms come unevenly.
const STOCK: usize = RATE as usize / 25 * 2;

/// Whole frames of 32-bit stereo from a device; the rest stays.
pub fn frames(bytes: &mut VecDeque<u8>) -> Vec<f32> {
    let whole = bytes.len() / 8 * 8;
    let bytes: Vec<u8> = bytes.drain(..whole).collect();
    bytes
        .as_chunks::<4>()
        .0
        .iter()
        .map(|b| f32::from_le_bytes(*b))
        .collect()
}

#[derive(Default)]
pub struct Queue {
    sound: VecDeque<f32>,
    /// How much is gathered before the sound begins, also after a break.
    stock: usize,
    flows: bool,
}

impl Queue {
    /// Without gaps between pieces that come late, 40 ms later.
    pub fn even() -> Self {
        Self {
            stock: STOCK,
            ..Self::default()
        }
    }

    /// Ready samples (left, right, …).
    pub fn push(&mut self, samples: impl IntoIterator<Item = f32>) {
        self.sound.extend(samples);
        // The clocks of two devices differ a little: the even queue must not grow for hours.
        let (max, keep) = match self.stock {
            0 => (MAX, MAX),
            stock => (stock * 4, stock),
        };
        if self.sound.len() > max {
            let extra = (self.sound.len() - keep + 1) & !1;
            self.sound.drain(..extra);
        }
    }

    /// Sound of a WebRTC track: 16 bit, any rate and number of channels.
    pub fn push_pcm16(&mut self, pcm: &[i16], rate: u32, channels: usize) {
        if channels == 0 || rate == 0 {
            return;
        }
        let frames = pcm.len() / channels;
        if frames == 0 {
            return;
        }
        let at = |frame: usize, channel: usize| {
            f32::from(pcm[frame * channels + channel.min(channels - 1)]) / 32_768.0
        };
        let out = (frames as u64 * u64::from(RATE) / u64::from(rate)) as usize;
        let mut samples = Vec::with_capacity(out * 2);
        for i in 0..out {
            let pos = i as f64 * f64::from(rate) / f64::from(RATE);
            let a = (pos as usize).min(frames - 1);
            let b = (a + 1).min(frames - 1);
            let k = (pos - a as f64) as f32;
            for c in 0..2 {
                samples.push(at(a, c) + (at(b, c) - at(a, c)) * k);
            }
        }
        self.push(samples);
    }

    /// Mono sound with full scale `full`, any rate.
    pub fn push_mono(&mut self, samples: &[f32], full: f32, rate: u32) {
        if samples.is_empty() || rate == 0 {
            return;
        }
        let out = (samples.len() as u64 * u64::from(RATE) / u64::from(rate)) as usize;
        let step = f64::from(rate) / f64::from(RATE);
        self.push((0..out).flat_map(|i| {
            let pos = i as f64 * step;
            let a = (pos as usize).min(samples.len() - 1);
            let b = (a + 1).min(samples.len() - 1);
            let v = samples[a] + (samples[b] - samples[a]) * (pos - a as f64) as f32;
            [v / full; 2]
        }));
    }

    /// Add to `out`; what is missing is silence.
    pub fn mix_into(&mut self, out: &mut [f32], audible: bool) {
        if out.is_empty() || (!self.flows && self.sound.len() < self.stock) {
            return;
        }
        let n = out.len().min(self.sound.len());
        self.flows = n == out.len();
        for (o, s) in out.iter_mut().zip(self.sound.drain(..n)) {
            if audible {
                *o += s;
            }
        }
    }
}

/// How much sound it is time to give: an even stream even if the source is silent.
pub struct Clock {
    start: Instant,
    sent: u64,
}

impl Clock {
    pub fn new() -> Self {
        Self {
            start: Instant::now(),
            sent: 0,
        }
    }

    /// Silence of the needed length into which sources are mixed.
    pub fn due(&mut self) -> Vec<f32> {
        let now = self.start.elapsed().as_micros() as u64 * u64::from(RATE) / 1_000_000;
        let frames = now.saturating_sub(self.sent);
        self.sent = now;
        vec![0.0; frames as usize * 2]
    }
}

pub fn to_pcm16(samples: &[f32]) -> Vec<u8> {
    samples
        .iter()
        .flat_map(|s| ((s.clamp(-1.0, 1.0) * f32::from(i16::MAX)) as i16).to_le_bytes())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mono_16k_becomes_stereo_48k() {
        let mut q = Queue::default();
        q.push_pcm16(&[16_384; 160], 16_000, 1);
        let mut out = vec![0.0; 960];
        q.mix_into(&mut out, true);
        assert!(out.iter().all(|s| (s - 0.5).abs() < 1e-6));
    }

    #[test]
    fn microphone_of_webrtc_becomes_stereo_48k() {
        let mut q = Queue::default();
        q.push_mono(&[16_384.0; 160], 32_768.0, 16_000);
        let mut out = vec![0.0; 960];
        q.mix_into(&mut out, true);
        assert!(out.iter().all(|s| (s - 0.5).abs() < 1e-6));
    }

    #[test]
    fn an_even_queue_gathers_a_stock_first() {
        let mut q = Queue::even();
        let mut out = [0.0; 960];
        q.push([0.5; 960]);
        q.mix_into(&mut out, true);
        assert_eq!(out, [0.0; 960], "one piece is not enough");
        q.push(vec![0.5; STOCK]);
        q.mix_into(&mut out, true);
        assert_eq!(out, [0.5; 960]);
        // It has run dry: the rest is given, then the stock is gathered again.
        let mut rest = vec![0.0; STOCK + 2];
        q.mix_into(&mut rest, true);
        assert_eq!((rest[STOCK - 1], rest[STOCK]), (0.5, 0.0));
        q.push([0.5; 960]);
        let mut out = [0.0; 960];
        q.mix_into(&mut out, true);
        assert_eq!(out, [0.0; 960]);
        // A clock that runs ahead does not make the sound late.
        q.push(vec![0.5; STOCK * 5]);
        assert_eq!(q.sound.len(), STOCK);
    }

    #[test]
    fn muted_source_is_consumed_but_silent() {
        let mut q = Queue::default();
        q.push([0.5; 4]);
        let mut out = vec![0.0; 2];
        q.mix_into(&mut out, false);
        assert_eq!(out, [0.0, 0.0]);
        q.mix_into(&mut out, true);
        assert_eq!(out, [0.5, 0.5]);
        q.mix_into(&mut out, true);
        assert_eq!(out, [0.5, 0.5], "an empty queue gives silence");
    }
}
