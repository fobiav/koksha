//! Everything the sound of a microphone goes through: modules, the neural cleaning and modules again,
//! in the order the person has chosen. The usual processing is the cleaning alone.

use super::dsp::{Chain, Meters, MicSettings, Part};
use super::fresh::Live;

/// One stream of sound being processed: a call, the microphone test or the sample.
pub struct Whole {
    rate: u32,
    settings: Option<MicSettings>,
    parts: [Part; 2],
    before: Chain,
    voice: Option<Live>,
    pub(super) after: Chain,
}

impl Whole {
    /// `auto_db` is the gain found for this microphone earlier.
    pub fn new(rate: u32, auto_db: f32) -> Self {
        Self {
            rate,
            settings: None,
            parts: Part::both(&MicSettings::NOTHING),
            before: Chain::new(rate, 0.0),
            voice: None,
            after: Chain::new(rate, auto_db),
        }
    }

    /// Whether it is made for a sound of this rate.
    pub fn fits(&self, rate: u32) -> bool {
        self.rate == rate
    }

    /// The automatic gain found, dB.
    pub fn auto_db(&self) -> f32 {
        self.after.auto_db()
    }

    /// The gain is known already; what has been heard no longer counts.
    pub fn set_auto_db(&mut self, db: f32) {
        self.after.set_auto_db(db);
    }

    /// Samples in place; `full` is the full-scale value (1.0 or 32768.0).
    pub fn process(&mut self, samples: &mut [f32], full: f32, settings: &MicSettings) {
        if self.settings.as_ref() != Some(settings) {
            self.settings = Some(*settings);
            self.parts = Part::both(settings);
        }
        samples.iter_mut().for_each(|s| *s /= full);
        self.before.process(samples, &self.parts[0]);
        match settings.voice {
            Some(wanted) => self
                .voice
                .get_or_insert_with(|| Live::new(self.rate, wanted))
                .process(samples, wanted),
            None => self.voice = None,
        }
        self.after.process(samples, &self.parts[1]);
        samples.iter_mut().for_each(|s| *s *= full);
    }

    /// What the modules did with the last chunk.
    pub fn meters(&self) -> Meters {
        self.before.meters().then(self.after.meters())
    }

    /// The loudest sample of the last chunk as the gate hears it; without one, before the cleaning.
    pub fn peak(&self) -> f32 {
        let gate_last = self.parts[1].gates();
        (if gate_last { &self.after } else { &self.before }).peak()
    }

    /// Average volume of the last chunk before the gain, dB: what the calibration measures.
    pub fn level_db(&self) -> f32 {
        self.before.level_db()
    }

    /// How much later the sound comes out with these settings, seconds.
    pub fn delay(rate: u32, settings: &MicSettings) -> f32 {
        let voice = settings.voice.map_or(0.0, |v| Live::delay(rate, v));
        voice
            + Part::both(settings)
                .iter()
                .map(|p| p.delay(rate))
                .sum::<f32>()
    }
}

#[cfg(test)]
mod tests {
    use koksha_voice::voice::Settings;

    use super::super::dsp::{Gate, Module, ORDER};
    use super::*;

    fn run(settings: &MicSettings, level: f32) -> (f32, Whole) {
        let mut whole = Whole::new(48_000, 0.0);
        let mut sound: Vec<f32> = (0..48_000)
            .map(|i| (i as f32 * 0.05).sin() * level)
            .collect();
        sound
            .chunks_mut(480)
            .for_each(|p| whole.process(p, 1.0, settings));
        let peak = sound[24_000..].iter().fold(0.0f32, |m, s| m.max(s.abs()));
        (peak, whole)
    }

    #[test]
    fn the_order_decides_what_the_gate_hears() {
        // The gain lifts the voice over the threshold: only a gate after it stays open.
        let gate = |order| MicSettings {
            order,
            gain_db: 20.0,
            gate: Some(Gate {
                threshold_db: -30.0,
                reduce_db: 80.0,
                hold: 0.0,
                release: 0.05,
            }),
            ..MicSettings::NOTHING
        };
        let mut first = ORDER;
        first.swap(2, 3);
        assert_eq!(first[2], Module::Gate);
        assert!(run(&gate(first), 0.01).0 < 0.001);
        let (peak, whole) = run(&gate(ORDER), 0.01);
        assert!((0.09..0.11).contains(&peak), "{peak}");
        assert!((whole.peak() - 0.1).abs() < 0.01);
    }

    #[test]
    fn the_cleaning_stands_between_the_modules() {
        let voice = Settings {
            noise: false,
            ..Settings::usual()
        };
        let settings = MicSettings {
            voice: Some(voice),
            gain_db: -40.0,
            ..MicSettings::NOTHING
        };
        // The voice comes out at its volume, and the gain after it is heard.
        let (peak, whole) = run(&settings, 0.05);
        assert!(peak > 0.0 && peak < 0.01, "{peak}");
        assert!(whole.voice.is_some());
        assert!(Whole::delay(48_000, &settings) > 0.01);
        assert_eq!(Whole::delay(48_000, &MicSettings::NOTHING), 0.0);
    }
}
