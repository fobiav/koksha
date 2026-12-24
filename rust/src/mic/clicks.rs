//! Removes everything that is not a voice, first of all clicks of the mouse and the keyboard: a
//! small neural network (RNNoise) cleans the sound and says how likely it is speech. Between words
//! the microphone is closed altogether, so a click is not heard at all; during speech it only gets
//! quieter.

use std::collections::VecDeque;

use nnnoiseless::DenoiseState;

use super::dsp::from_db;

/// The only rate the network knows, and the size of its pieces (10 ms).
const RATE: f32 = 48_000.0;
const FRAME: usize = DenoiseState::FRAME_SIZE;
/// Full scale for the network.
const FULL: f32 = 32_768.0;
/// Speech is more likely than this in several pieces in a row: a click is shorter than any sound of
/// speech. The microphone then stays open for this many pieces.
const SPEECH: f32 = 0.75;
const IN_A_ROW: usize = 3;
const HOLD: u32 = 20;
/// What is left between words, dB.
const CLOSED: f32 = -45.0;

/// State of one sound stream; the sound comes out 40 ms later.
#[derive(Clone)]
pub struct Clicks {
    /// Nothing when off or at a rate the network does not know.
    net: Option<Box<DenoiseState<'static>>>,
    input: Vec<f32>,
    /// Cleaned pieces waiting for what comes after them, and what is ready.
    waiting: VecDeque<Vec<f32>>,
    ready: Vec<f32>,
    filled: usize,
    /// How many pieces in a row were speech.
    speech: usize,
    hold: u32,
    open: f32,
}

impl std::fmt::Debug for Clicks {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Clicks")
            .field("on", &self.net.is_some())
            .finish()
    }
}

impl Clicks {
    /// How much later the sound comes out, seconds: the piece being collected, the one the network
    /// holds and those that wait.
    pub const DELAY: f32 = (IN_A_ROW + 1) as f32 * 0.01;

    pub fn new() -> Self {
        Self {
            net: None,
            input: vec![0.0; FRAME],
            waiting: vec![vec![0.0; FRAME]; IN_A_ROW - 1].into(),
            ready: vec![0.0; FRAME],
            filled: 0,
            speech: 0,
            hold: 0,
            open: 1.0,
        }
    }

    pub fn process(&mut self, samples: &mut [f32], rate: f32, on: bool) {
        if !on || rate != RATE {
            if self.net.is_some() {
                *self = Self::new();
            }
            return;
        }
        for s in samples {
            self.input[self.filled] = *s * FULL;
            *s = self.ready[self.filled];
            self.filled += 1;
            if self.filled == FRAME {
                self.filled = 0;
                self.frame();
            }
        }
    }

    fn frame(&mut self) {
        let net = self.net.get_or_insert_with(DenoiseState::new);
        let mut piece = std::mem::take(&mut self.ready);
        let speech = net.process_frame(&mut piece, &self.input);
        self.waiting.push_back(piece);
        // The start of a word opens the microphone before it.
        self.ready = self.waiting.pop_front().unwrap_or_else(|| vec![0.0; FRAME]);
        self.speech = if speech >= SPEECH { self.speech + 1 } else { 0 };
        if self.speech >= IN_A_ROW {
            self.hold = HOLD;
        } else {
            self.hold = self.hold.saturating_sub(1);
        }
        let target = if self.hold > 0 { 1.0 } else { from_db(CLOSED) };
        // Opens within a piece, closes softly.
        let step = if target > self.open { 0.02 } else { 0.002 };
        for s in &mut self.ready {
            self.open += (target - self.open) * step;
            *s = *s / FULL * self.open;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::mic::dsp::to_db;

    fn peak(samples: &[f32]) -> f32 {
        to_db(samples.iter().fold(0.0, |m, s| m.max(s.abs())))
    }

    /// Four seconds of a quiet room where someone types: a crackle and the ring of a key.
    fn typing() -> Vec<f32> {
        let mut seed = 1u32;
        let mut random = move || {
            seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
            (seed >> 8) as f32 / (1 << 24) as f32
        };
        let mut sound: Vec<f32> = (0..192_000).map(|_| (random() - 0.5) * 0.001).collect();
        let mut at = 48_000;
        while at < sound.len() - 4_000 {
            let (loud, high, low) = (
                0.03 + 0.12 * random(),
                1_800.0 + 1_700.0 * random(),
                200.0 + 200.0 * random(),
            );
            for (i, s) in sound[at..at + 2_900].iter_mut().enumerate() {
                let t = i as f32 / RATE;
                let tone = |hz: f32| (std::f32::consts::TAU * hz * t).sin();
                *s += loud
                    * ((random() * 2.0 - 1.0) * (-t / 0.003).exp()
                        + 0.5 * tone(high) * (-t / 0.006).exp()
                        + 0.4 * tone(low) * (-t / 0.01).exp());
            }
            at += 4_000 + (random() * 10_000.0) as usize;
        }
        sound
    }

    #[test]
    fn clicks_between_words_disappear() {
        let source = typing();
        let mut out = source.clone();
        let mut clicks = Clicks::new();
        for piece in out.chunks_mut(480) {
            clicks.process(piece, RATE, true);
        }
        // The first moments are for getting used to the sound.
        let (before, after) = (peak(&source[24_000..]), peak(&out[24_000..]));
        assert!(before - after > 40.0, "{before} dB became {after} dB");
    }

    #[test]
    fn untouched_when_off_or_at_another_rate() {
        for (rate, on) in [(RATE, false), (16_000.0, true)] {
            let source = typing();
            let mut out = source.clone();
            Clicks::new().process(&mut out, rate, on);
            assert_eq!(out, source);
        }
    }

    /// `KOKSHA_VOICE=in.f32` (48 kHz, mono): writes what is left of it next to it, to listen to.
    #[test]
    #[ignore = "needs a recording"]
    fn process_a_recording() -> std::io::Result<()> {
        let path = std::env::var("KOKSHA_VOICE").unwrap_or_default();
        let raw = std::fs::read(&path)?;
        let mut sound: Vec<f32> = raw
            .as_chunks::<4>()
            .0
            .iter()
            .map(|b| f32::from_le_bytes(*b))
            .collect();
        let mut clicks = Clicks::new();
        for piece in sound.chunks_mut(480) {
            clicks.process(piece, RATE, true);
        }
        let out: Vec<u8> = sound.iter().flat_map(|s| s.to_le_bytes()).collect();
        std::fs::write(format!("{path}.out"), out)
    }
}
