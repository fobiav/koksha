//! Draws the tops of the wave that an overloaded microphone has cut off: a smooth curve through the
//! points before and after the cut, with the same slopes. Works only on the cut samples; the rest
//! of the sound is not touched. The result may be louder than the full scale.

use std::collections::VecDeque;

/// From here on a sample is cut.
const CUT: f32 = 0.985;
/// Longer cuts cannot be guessed, seconds.
const LONGEST: f32 = 0.002;
const MOST: f32 = 3.0;

#[derive(Debug, Clone)]
pub struct Declip {
    longest: usize,
    /// The sound waits here for the end of a cut: two samples before it and two after are needed.
    waiting: VecDeque<f32>,
    /// How many of the last samples are cut.
    run: usize,
    /// If not, the sound only waits.
    pub on: bool,
}

impl Declip {
    pub fn new(rate: u32) -> Self {
        let longest = (rate as f32 * LONGEST) as usize;
        Self {
            longest,
            waiting: vec![0.0; longest + 4].into(),
            run: 0,
            on: true,
        }
    }

    /// Samples.
    pub fn delay(&self) -> usize {
        self.longest + 4
    }

    pub fn next(&mut self, x: f32) -> f32 {
        let n = self.waiting.len();
        if x.abs() >= CUT {
            self.run += 1;
        } else if self.run > 0 {
            // The first sample after the cut is known; its slope is that of the way back.
            if self.on && (2..=self.longest).contains(&self.run) {
                self.draw(n - self.run, x);
            }
            self.run = 0;
        }
        self.waiting.push_back(x);
        self.waiting.pop_front().unwrap_or(0.0)
    }

    /// `from`: the first cut sample, `after`: the sample after the last one.
    fn draw(&mut self, from: usize, after: f32) {
        let w = &mut self.waiting;
        let (before, earlier) = (w[from - 1], w[from - 2]);
        let sign = w[from].signum();
        let len = (self.run + 1) as f32;
        // The slope at the end is not known yet: as steep as it falls from the ceiling.
        let up = (before - earlier) * len;
        let down = (after - sign) * len;
        for i in 0..self.run {
            let t = (i + 1) as f32 / len;
            let (t2, t3) = (t * t, t * t * t);
            let y = (2.0 * t3 - 3.0 * t2 + 1.0) * before
                + (t3 - 2.0 * t2 + t) * up
                + (3.0 * t2 - 2.0 * t3) * after
                + (t3 - t2) * down;
            w[from + i] = sign * (sign * y).clamp(CUT, MOST);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_cut_wave_becomes_closer_to_the_whole_one() {
        let whole: Vec<f32> = (0..9_600).map(|i| 1.5 * (i as f32 * 0.05).sin()).collect();
        let mut d = Declip::new(48_000);
        let late = d.delay();
        let out: Vec<f32> = whole.iter().map(|x| d.next(x.clamp(-1.0, 1.0))).collect();
        let error = |y: &dyn Fn(usize) -> f32| -> f32 {
            (0..9_000).map(|i| (y(i) - whole[i]).powi(2)).sum()
        };
        let cut = error(&|i| whole[i].clamp(-1.0, 1.0));
        let drawn = error(&|i| out[i + late]);
        assert!(drawn < cut / 4.0, "{cut} {drawn}");
    }

    #[test]
    fn a_whole_wave_is_not_touched() {
        let mut d = Declip::new(48_000);
        let late = d.delay();
        let x: Vec<f32> = (0..4_800).map(|i| 0.9 * (i as f32 * 0.1).sin()).collect();
        let y: Vec<f32> = x.iter().map(|x| d.next(*x)).collect();
        assert_eq!(x[..4_000], y[late..4_000 + late]);
    }
}
