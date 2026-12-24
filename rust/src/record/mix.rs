//! Sound queue of a source: 48 kHz, stereo, samples −1…1.
#![cfg_attr(not(windows), allow(dead_code))]

use std::collections::VecDeque;

pub const RATE: u32 = 48_000;

/// No more than half a second is kept in the queue: otherwise the sound lags.
const MAX: usize = RATE as usize;

#[derive(Default)]
pub struct Queue(VecDeque<f32>);

impl Queue {
    /// Ready samples (left, right, …).
    pub fn push(&mut self, samples: impl IntoIterator<Item = f32>) {
        self.0.extend(samples);
        let extra = self.0.len().saturating_sub(MAX) & !1;
        self.0.drain(..extra);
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
        let n = out.len().min(self.0.len());
        for (o, s) in out.iter_mut().zip(self.0.drain(..n)) {
            if audible {
                *o += s;
            }
        }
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
