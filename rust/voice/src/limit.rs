//! Keeps the sound under the ceiling: sees it 5 ms ahead and turns the volume down smoothly. The
//! same way as `Lookahead` in `rust/src/mic/dsp.rs`, where it stays after the integration.

use std::collections::VecDeque;

pub const LOOKAHEAD: f32 = 0.005;
const RELEASE: f32 = 0.08;

pub struct Limiter {
    size: usize,
    recover: f32,
    sound: VecDeque<f32>,
    /// Gains that may still be the lowest in the window, with the numbers of their samples.
    lowest: VecDeque<(u64, f32)>,
    gains: VecDeque<f32>,
    sum: f64,
    gain: f32,
    count: u64,
}

impl Limiter {
    pub fn new(rate: f32) -> Self {
        let size = ((rate * LOOKAHEAD) as usize).max(1);
        Self {
            size,
            recover: 1.0 - (-1.0 / (rate * RELEASE)).exp(),
            sound: vec![0.0; size].into(),
            lowest: VecDeque::with_capacity(size + 2),
            gains: vec![1.0; size].into(),
            sum: size as f64,
            gain: 1.0,
            count: 0,
        }
    }

    pub fn next(&mut self, sample: f32, ceiling: f32) -> f32 {
        let need = (ceiling / sample.abs().max(1e-9)).min(1.0);
        while self.lowest.back().is_some_and(|(_, g)| *g >= need) {
            self.lowest.pop_back();
        }
        self.lowest.push_back((self.count, need));
        while self
            .lowest
            .front()
            .is_some_and(|(at, _)| at + (self.size as u64) < self.count)
        {
            self.lowest.pop_front();
        }
        self.count += 1;
        let lowest = self.lowest.front().map_or(1.0, |(_, g)| *g);
        self.gain = (self.gain + self.recover * (1.0 - self.gain)).min(lowest);
        self.gains.push_back(self.gain);
        self.sum += f64::from(self.gain) - f64::from(self.gains.pop_front().unwrap_or(1.0));
        self.sound.push_back(sample);
        let sound = self.sound.pop_front().unwrap_or(0.0);
        (sound * (self.sum / self.size as f64) as f32).clamp(-ceiling, ceiling)
    }
}
