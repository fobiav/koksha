//! Finds this app in the sound that is taken for a stream. Programs for sound (virtual devices of
//! headsets, mixers) play everything once more under their own name, so no choice of processes is
//! enough: what we play is compared with what is taken.
//!
//! Both are looked at at a low rate, on one line of time. A copy, however it is mixed with other
//! sounds, shows as one delay at which they are alike, second after second; sounds that have nothing
//! in common are equally unlike at every delay.
#![cfg_attr(not(windows), allow(dead_code))]

use std::collections::VecDeque;

use crate::record::mix::RATE;

/// Enough for the voice, and quick to compare.
const LOW: usize = 4_000;
const STEP: usize = RATE as usize / LOW;
/// Compared at once.
const WINDOW: usize = LOW;
/// The copy may be later than ours by this much, or earlier: they come by different ways.
const LATER: usize = LOW * 3 / 10;
const EARLIER: usize = LOW / 10;
/// A longer break in the packets is silence, not a late packet.
const BREAK: i64 = LOW as i64 / 20;
/// Quieter there is nothing to compare.
const QUIET: f32 = 1e-4;
/// How much of what was found stays for the next second.
const MEMORY: f32 = 0.85;
/// The best delay is this many times above all of them on average. Sounds with nothing in common
/// stay below 6.
const SURE: f32 = 9.0;
/// Seconds before a decision.
const ENOUGH: u32 = 3;

/// The last sound at the low rate, with its place in time.
#[derive(Default)]
pub struct Trail {
    sound: VecDeque<f32>,
    /// The number of the sample after the last one, from the beginning of time.
    end: i64,
    sum: f32,
    count: usize,
    last: f32,
}

impl Trail {
    /// Stereo sound that has come now; `now` is in seconds, the same clock for everyone.
    pub fn push(&mut self, stereo: &[f32], now: f64) {
        let at = (now * LOW as f64) as i64 - (stereo.len() / 2 / STEP) as i64;
        if at - self.end > BREAK {
            let missing = (at - self.end).min(Self::KEEP as i64) as usize;
            self.sound.extend(std::iter::repeat_n(0.0, missing));
            self.end = at;
        }
        for frame in stereo.as_chunks::<2>().0 {
            self.sum += frame[0] + frame[1];
            self.count += 1;
            if self.count == STEP {
                let level = self.sum / (STEP * 2) as f32;
                // Changes, not levels: otherwise low notes hide everything.
                self.sound.push_back(level - self.last);
                self.end += 1;
                (self.last, self.sum, self.count) = (level, 0.0, 0);
            }
        }
        let extra = self.sound.len().saturating_sub(Self::KEEP);
        self.sound.drain(..extra);
    }

    const KEEP: usize = WINDOW + LATER + EARLIER + LOW / 2;

    /// Samples `from..from + size` in time, `None`: not here (yet).
    fn piece(&self, from: i64, size: usize) -> Option<Vec<f32>> {
        let start = self.end - self.sound.len() as i64;
        let skip = usize::try_from(from - start).ok()?;
        (skip + size <= self.sound.len())
            .then(|| self.sound.range(skip..skip + size).copied().collect())
    }
}

/// Whether one sound is heard in another; asked about once a second.
#[derive(Default)]
pub struct Leak {
    alike: Vec<f32>,
    seconds: u32,
}

impl Leak {
    /// `true`: `ours` is heard in `theirs`.
    pub fn check(&mut self, ours: &Trail, theirs: &Trail) -> bool {
        let from = ours.end.min(theirs.end - LATER as i64) - WINDOW as i64;
        let (Some(a), Some(b)) = (
            ours.piece(from, WINDOW),
            theirs.piece(from - EARLIER as i64, WINDOW + EARLIER + LATER),
        ) else {
            return false;
        };
        let loud = |s: &[f32]| (s.iter().map(|x| x * x).sum::<f32>() / s.len() as f32).sqrt();
        let (la, lb) = (loud(&a), loud(&b));
        if la < QUIET || lb < QUIET {
            return false;
        }
        self.alike.resize(EARLIER + LATER, 0.0);
        let full = la * lb * WINDOW as f32;
        for (delay, all) in self.alike.iter_mut().enumerate() {
            let now: f32 = dot(&a, &b[delay..delay + WINDOW]) / full;
            *all = *all * MEMORY + now;
        }
        self.seconds += 1;
        let best = self.alike.iter().fold(0.0f32, |m, x| m.max(x.abs()));
        self.seconds >= ENOUGH && best > SURE * loud(&self.alike)
    }
}

/// In lanes, so that the processor counts several at once.
fn dot(a: &[f32], b: &[f32]) -> f32 {
    let (a, b) = (a.as_chunks::<8>().0, b.as_chunks::<8>().0);
    let mut sum = [0.0f32; 8];
    for (x, y) in a.iter().zip(b) {
        for i in 0..8 {
            sum[i] += x[i] * y[i];
        }
    }
    sum.iter().sum()
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Something like speech: noise through two resonances, louder and quieter four times a second.
    struct Voice {
        seed: u32,
        low: [f32; 2],
        at: usize,
        hz: f32,
    }

    impl Voice {
        fn new(seed: u32, hz: f32) -> Self {
            Self {
                seed,
                low: [0.0; 2],
                at: 0,
                hz,
            }
        }
    }

    impl Iterator for Voice {
        type Item = f32;
        fn next(&mut self) -> Option<f32> {
            self.seed ^= self.seed << 13;
            self.seed ^= self.seed >> 17;
            self.seed ^= self.seed << 5;
            let noise = self.seed as f32 / u32::MAX as f32 - 0.5;
            let k = 1.98 * (std::f32::consts::TAU * self.hz / RATE as f32).cos();
            let s = noise + k * self.low[0] - 0.98 * self.low[1];
            self.low = [s, self.low[0]];
            self.at += 1;
            let slow = (self.at as f32 / RATE as f32 * 4.0 * std::f32::consts::TAU + self.hz).sin();
            Some(s * 0.02 * (0.6 + 0.4 * slow))
        }
    }

    /// Seconds until our voice is found in the game mixed with it at `volume`, 150 ms later.
    fn found(volume: f32, seconds: usize) -> Option<usize> {
        let rate = RATE as usize;
        let ours: Vec<f32> = Voice::new(7, 500.0).take(rate * seconds).collect();
        let game: Vec<f32> = Voice::new(99, 700.0).take(rate * seconds).collect();
        let late = rate * 15 / 100;
        let both = |s: f32| [s, s];
        let (mut a, mut b, mut leak) = (Trail::default(), Trail::default(), Leak::default());
        for piece in 0..seconds * 100 {
            let now = 5.0 + (piece + 1) as f64 / 100.0;
            let range = piece * rate / 100..(piece + 1) * rate / 100;
            let mine: Vec<f32> = ours[range.clone()].iter().flat_map(|s| both(*s)).collect();
            let theirs: Vec<f32> = range
                .map(|i| game[i] + volume * i.checked_sub(late).map_or(0.0, |j| ours[j]))
                .flat_map(both)
                .collect();
            a.push(&mine, now);
            // Packets come unevenly.
            b.push(&theirs, now + (piece % 3) as f64 * 0.004);
            if piece % 100 == 99 && leak.check(&a, &b) {
                return Some(piece / 100 + 1);
            }
        }
        None
    }

    #[test]
    fn our_voice_is_found_in_the_sound_of_another_program() {
        assert!(found(1.0, 8).is_some_and(|s| s <= 5), "{:?}", found(1.0, 8));
        assert!(
            found(0.3, 12).is_some_and(|s| s <= 8),
            "{:?}",
            found(0.3, 12)
        );
    }

    #[test]
    fn different_sounds_are_not_taken_for_ours() {
        assert_eq!(found(0.0, 60), None);
    }

    #[test]
    fn the_same_note_is_not_our_voice() {
        let (mut a, mut b, mut leak) = (Trail::default(), Trail::default(), Leak::default());
        let note = |from: usize| -> Vec<f32> {
            (from..from + 480)
                .map(|i| (std::f32::consts::TAU * 440.0 * i as f32 / RATE as f32).sin() * 0.3)
                .flat_map(|s| [s, s])
                .collect()
        };
        for piece in 0..3000 {
            let now = (piece + 1) as f64 / 100.0;
            a.push(&note(piece * 480), now);
            b.push(&note(piece * 480 + 77), now);
            assert!(!(piece % 100 == 99 && leak.check(&a, &b)));
        }
    }

    #[test]
    fn a_break_is_silence() {
        let mut t = Trail::default();
        t.push(&[0.1; 960], 1.0);
        let end = t.end;
        t.push(&[0.1; 960], 1.5);
        assert_eq!(t.end - end, LOW as i64 / 2);
    }
}
