//! Everything together: samples of the microphone in, the processed voice out.

use crate::clean::{Clean, LATE};
use crate::listen::HOP;
use crate::spectrum::NUMBERS;
use crate::voice::{MEMORY, Report, Rest, Settings, Voice};
use crate::wide::Wide;

/// The two neural networks. They are outside, so that the app chooses what runs them; see
/// `native.rs` for ONNX Runtime.
pub trait Nets {
    /// DPDFNet-2: `spec` (1×1×481×2) and `state_in` (56436) are replaced by `spec_e` and `state_out`.
    fn clean(&mut self, spec: &mut [f32; NUMBERS], state: &mut Vec<f32>);
    /// BBWENet of Opus: `osce_bwe` with 160 samples.
    fn wide(&mut self, narrow: &[i16; HOP / 3]) -> [i16; HOP];
}

pub struct Chain {
    rate: u32,
    settings: Settings,
    voice: Voice,
    clean: Clean,
    rest: Rest,
    wide: Wide,
    /// The microphone gives nothing above 8 kHz.
    narrow: bool,
}

impl Chain {
    /// `memory`: what [`Self::memory`] gave for this microphone the last time, if anything.
    pub fn new(rate: u32, settings: Settings, memory: Option<&[f32]>) -> Self {
        let late = if settings.noise { LATE } else { 0 };
        let memory = memory.filter(|m| m.len() == MEMORY && m.iter().all(|n| n.is_finite()));
        let mut voice = Voice::new(rate, memory.map_or(0.0, |m| m[0]), late);
        voice.set(settings);
        if let Some(memory) = memory {
            voice.remember(memory);
        }
        Self {
            rate,
            settings,
            voice,
            clean: Clean::default(),
            rest: Rest::new(late),
            wide: Wide::default(),
            narrow: memory.is_some_and(|m| m[MEMORY - 1] == 8_000.0),
        }
    }

    /// May be called during a talk. Turning the noise suppression on or off changes the delay, so the
    /// chain starts anew with what it already knows; everything else changes without a break.
    pub fn set(&mut self, settings: Settings) {
        if settings.noise == self.settings.noise {
            self.settings = settings;
            self.voice.set(settings);
        } else {
            *self = Self::new(self.rate, settings, Some(&self.memory()));
        }
    }

    /// Whether the others sound now or did a moment ago: with speakers they are heard in the microphone.
    pub fn others(&mut self, sound: bool) {
        self.voice.others(sound);
    }

    /// Any number of samples of one channel, in place; full scale is 1.
    pub fn process(&mut self, samples: &mut [f32], nets: &mut dyn Nets) {
        for _ in 0..self.voice.push(samples) {
            let piece = self.voice.before();
            let mut clean = if self.settings.noise {
                let layer = &mut self.clean;
                self.rest.next(&piece, self.voice.rests(), &mut |p| {
                    layer.next(p, &mut |spec, state| nets.clean(spec, state))
                })
            } else {
                piece
            };
            if let Some(top) = self.voice.report().top_hz {
                self.narrow = top == 8_000.0;
            }
            // `none` is the sound as it is.
            let highs = self.narrow && self.settings != Settings::none();
            if clean.iter().any(|x| *x != 0.0) {
                self.wide.next(&mut clean, highs, &mut |n| nets.wide(n));
            }
            self.voice.after(&clean);
        }
        self.voice.pull(samples);
    }

    /// How much later the sound comes out, seconds.
    pub fn delay(&self) -> f32 {
        self.voice.delay()
    }

    pub fn report(&self) -> Report {
        self.voice.report()
    }

    /// To keep for this microphone until the next talk.
    pub fn memory(&self) -> Vec<f32> {
        self.voice.memory()
    }

    /// How many pieces DPDFNet has worked on, for measurements.
    pub fn worked(&self) -> u64 {
        self.rest.worked
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Networks that change nothing: DPDFNet as late as the real one.
    #[derive(Default)]
    struct Plain(std::collections::VecDeque<[f32; NUMBERS]>);

    impl Nets for Plain {
        fn clean(&mut self, spec: &mut [f32; NUMBERS], _: &mut Vec<f32>) {
            self.0.push_back(*spec);
            // One more piece is late in the spectrum.
            *spec = if self.0.len() >= LATE {
                self.0.pop_front().unwrap()
            } else {
                [0.0; NUMBERS]
            };
        }

        fn wide(&mut self, _: &[i16; HOP / 3]) -> [i16; HOP] {
            [0; HOP]
        }
    }

    fn tone(len: usize) -> Vec<f32> {
        (0..len).map(|i| (i as f32 * 0.03).sin() * 0.2).collect()
    }

    #[test]
    fn none_changes_nothing_but_the_time() {
        let mut chain = Chain::new(48_000, Settings::none(), None);
        let source = tone(48_000);
        let mut out = source.clone();
        out.chunks_mut(480)
            .for_each(|p| chain.process(p, &mut Plain::default()));
        let late = (chain.delay() * 48_000.0).round() as usize;
        assert!(late < 48 * 20);
        let same = out[late..]
            .iter()
            .zip(&source)
            .all(|(a, b)| (a - b).abs() < 1e-3);
        assert!(same);
    }

    #[test]
    fn the_levels_can_be_changed_during_a_talk() {
        let mut nets = Plain::default();
        let mut chain = Chain::new(48_000, Settings::usual(), None);
        assert!((0.06..0.075).contains(&chain.delay()));
        for level in [Settings::most(), Settings::none(), Settings::usual()] {
            let mut sound = tone(24_000);
            sound
                .chunks_mut(480)
                .for_each(|p| chain.process(p, &mut nets));
            assert!(sound.iter().all(|x| x.is_finite() && x.abs() < 1.0));
            chain.set(level);
        }
        assert_eq!(chain.memory().len(), MEMORY);
    }

    #[test]
    fn the_network_rests_before_the_first_words_too() {
        let mut nets = Plain::default();
        let mut chain = Chain::new(48_000, Settings::usual(), None);
        vec![0.0; 48_000 * 5]
            .chunks_mut(480)
            .for_each(|p| chain.process(p, &mut nets));
        let quiet = chain.worked();
        assert!(quiet < 300, "{quiet} pieces of 500");
        tone(48_000)
            .chunks_mut(480)
            .for_each(|p| chain.process(p, &mut nets));
        assert!(chain.worked() >= quiet + 100);
    }
}
