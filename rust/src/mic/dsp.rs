//! Microphone processing on top of WebRTC: low cut, sensitivity threshold, compressor, gain,
//! automatic gain and limiter. Pure sample processing without the system (tested on any platform).

/// What to do with the microphone sound.
#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct MicSettings {
    /// Below this level (dB) the microphone is silent; `None` for no threshold.
    pub gate_db: Option<f32>,
    /// Gain, dB.
    pub gain_db: f32,
    /// Cut rumble below 100 Hz.
    pub high_pass: bool,
    /// Keep the voice at one volume; the gain found is remembered.
    pub auto_gain: bool,
    /// Compressor strength 1…10; `None` for off.
    pub compress: Option<f32>,
    /// Never louder than −6 dB.
    pub limiter: bool,
}

/// Automatic gain: the target volume and the limits, dB.
const AUTO_TARGET: f32 = -23.0;
const AUTO_RANGE: (f32, f32) = (-24.0, 18.0);
/// Quieter than this is not speech.
const SPEECH_FLOOR: f32 = -58.0;
/// Limiter ceiling.
const LIMIT: f32 = 0.501;
/// After gain the sound never gets louder than this (slightly below the maximum, to avoid
/// crackling).
const CEILING: f32 = 0.95;
/// How long the threshold stays open after the last loud sound, seconds.
const HOLD: f32 = 0.25;

pub fn from_db(db: f32) -> f32 {
    10f32.powf(db / 20.0)
}

pub fn to_db(level: f32) -> f32 {
    20.0 * level.max(1e-6).log10()
}

/// Processing state of one sound stream.
#[derive(Debug, Clone)]
pub struct Chain {
    rate: f32,
    high_pass: HighPass,
    envelope: f32,
    open: f32,
    hold: f32,
    /// Level for the compressor and its current attenuation, dB.
    comp_level: f32,
    comp_db: f32,
    auto_db: f32,
    /// Average speech volume; `None` if nothing heard yet.
    speech_db: Option<f32>,
    heard: u32,
    auto_now: f32,
    limit: f32,
}

impl Chain {
    /// `auto_db` is the gain found for this microphone earlier.
    pub fn new(rate: u32, auto_db: f32) -> Self {
        let rate = rate.max(8_000);
        let auto_db = auto_db.clamp(AUTO_RANGE.0, AUTO_RANGE.1);
        Self {
            rate: rate as f32,
            high_pass: HighPass::new(rate),
            envelope: 0.0,
            open: 1.0,
            hold: 0.0,
            comp_level: 0.0,
            comp_db: 0.0,
            auto_db,
            speech_db: None,
            heard: 0,
            auto_now: from_db(auto_db),
            limit: 1.0,
        }
    }

    /// The automatic gain found, dB.
    pub fn auto_db(&self) -> f32 {
        self.auto_db
    }

    /// Fraction of the way to the target per sample with the time constant `seconds`.
    fn step(&self, seconds: f32) -> f32 {
        1.0 - (-1.0 / (self.rate * seconds)).exp()
    }

    /// Process samples in place; `full` is the full-scale value (1.0 or 32768.0).
    pub fn process(&mut self, samples: &mut [f32], full: f32, settings: MicSettings) {
        for s in samples.iter_mut() {
            *s /= full;
        }
        if settings.high_pass {
            self.high_pass.process(samples);
        }
        self.gate(samples, settings.gate_db.map(from_db));
        if let Some(amount) = settings.compress {
            self.compress(samples, amount.clamp(1.0, 10.0));
        }
        let gain = from_db(settings.gain_db);
        for s in samples.iter_mut() {
            *s *= gain;
        }
        if settings.auto_gain {
            self.auto(samples, settings.gate_db);
        }
        // With gain the limiter is always needed, otherwise loud laughter crackles.
        let ceiling = if settings.limiter || settings.auto_gain {
            Some(LIMIT)
        } else {
            (gain > 1.0).then_some(CEILING)
        };
        self.limit(samples, ceiling);
        for s in samples.iter_mut() {
            *s *= full;
        }
    }

    fn gate(&mut self, samples: &mut [f32], threshold: Option<f32>) {
        let (env_up, env_down) = (self.step(0.004), self.step(0.06));
        let (attack, release) = (self.step(0.003), self.step(0.12));
        for s in samples {
            let level = s.abs();
            let k = if level > self.envelope {
                env_up
            } else {
                env_down
            };
            self.envelope += k * (level - self.envelope);
            let target = match threshold {
                Some(t) if self.envelope <= t => {
                    if self.hold > 0.0 {
                        self.hold -= 1.0;
                        1.0
                    } else {
                        0.0
                    }
                }
                _ => {
                    self.hold = self.rate * HOLD;
                    1.0
                }
            };
            let k = if target > self.open { attack } else { release };
            self.open += k * (target - self.open);
            *s *= self.open;
        }
    }

    /// Makes loud parts quieter and everything together a little louder: the voice is more even.
    fn compress(&mut self, samples: &mut [f32], amount: f32) {
        let threshold = -12.0 - amount * 2.6;
        let slope = 1.0 - 1.0 / (1.5 + amount * 0.6);
        let makeup = amount * 0.7;
        let (attack, release) = (self.step(0.006), self.step(0.2));
        for s in samples {
            let level = s.abs();
            let k = if level > self.comp_level {
                attack
            } else {
                release
            };
            self.comp_level += k * (level - self.comp_level);
            self.comp_db = (threshold - to_db(self.comp_level)).min(0.0) * slope;
            *s *= from_db(self.comp_db + makeup);
        }
    }

    /// Adjusts to speech once per chunk (10 ms): raises quiet people smoothly, lowers loud ones
    /// quickly.
    fn auto(&mut self, samples: &mut [f32], gate_db: Option<f32>) {
        if samples.is_empty() {
            return;
        }
        let power = samples.iter().map(|s| s * s).sum::<f32>() / samples.len() as f32;
        let db = 10.0 * (power + 1e-12).log10();
        if db >= SPEECH_FLOOR.max(gate_db.map_or(SPEECH_FLOOR, |g| g - 6.0)) {
            // The numbers are for 100 ms, chunks here are shorter.
            let part = samples.len() as f32 / self.rate / 0.1;
            let known = self.speech_db.unwrap_or(db);
            let mut level = known + (db - known) * (0.08 * part);
            if db + self.auto_db > AUTO_TARGET + 8.0 {
                level = level.max(db - 4.0);
            }
            self.speech_db = Some(level);
            self.heard = self.heard.saturating_add(1);
            let want = (AUTO_TARGET - level).clamp(AUTO_RANGE.0, AUTO_RANGE.1);
            // A new microphone (the first 4 s of speech) adjusts faster.
            let up = if self.auto_db == 0.0 || self.heard < 400 {
                1.5
            } else {
                0.25
            };
            let down = if want < self.auto_db - 3.0 { 2.0 } else { 0.5 };
            self.auto_db += (want - self.auto_db).clamp(-down * part, up * part);
        }
        let (target, k) = (from_db(self.auto_db), self.step(0.08));
        for s in samples {
            self.auto_now += k * (target - self.auto_now);
            *s *= self.auto_now;
        }
    }

    fn limit(&mut self, samples: &mut [f32], ceiling: Option<f32>) {
        let Some(ceiling) = ceiling else {
            self.limit = 1.0;
            return;
        };
        let recover = self.step(0.08);
        for s in samples {
            self.limit += recover * (1.0 - self.limit);
            if s.abs() * self.limit > ceiling {
                self.limit = ceiling / s.abs();
            }
            *s *= self.limit;
        }
    }
}

/// Low cut (below 100 Hz).
#[derive(Debug, Clone)]
pub struct HighPass {
    k: [f32; 5],
    x: [f32; 2],
    y: [f32; 2],
}

impl HighPass {
    pub fn new(rate: u32) -> Self {
        let w = 2.0 * std::f32::consts::PI * 100.0 / rate as f32;
        let alpha = w.sin() / (2.0 * std::f32::consts::FRAC_1_SQRT_2);
        let a0 = 1.0 + alpha;
        let b = (1.0 + w.cos()) / 2.0 / a0;
        Self {
            k: [b, -2.0 * b, b, -2.0 * w.cos() / a0, (1.0 - alpha) / a0],
            x: [0.0; 2],
            y: [0.0; 2],
        }
    }

    pub fn process(&mut self, samples: &mut [f32]) {
        for s in samples {
            let x = *s;
            let y = self.k[0] * x + self.k[1] * self.x[0] + self.k[2] * self.x[1]
                - self.k[3] * self.y[0]
                - self.k[4] * self.y[1];
            self.x = [x, self.x[0]];
            self.y = [y, self.y[0]];
            *s = y;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const RATE: u32 = 48_000;

    fn tone(level: f32, seconds: f32, hz: f32) -> Vec<f32> {
        (0..(RATE as f32 * seconds) as usize)
            .map(|i| level * (2.0 * std::f32::consts::PI * hz * i as f32 / RATE as f32).sin())
            .collect()
    }

    fn peak(s: &[f32]) -> f32 {
        s.iter().fold(0.0, |m, v| m.max(v.abs()))
    }

    #[test]
    fn default_settings_leave_sound_alone() {
        let source = tone(0.5, 0.2, 440.0);
        let mut out = source.clone();
        Chain::new(RATE, 0.0).process(&mut out, 1.0, MicSettings::default());
        assert!(source.iter().zip(&out).all(|(a, b)| (a - b).abs() < 1e-4));
    }

    #[test]
    fn gate_silences_quiet_and_opens_for_voice() {
        let settings = MicSettings {
            gate_db: Some(-40.0),
            ..MicSettings::default()
        };
        let mut chain = Chain::new(RATE, 0.0);
        let mut quiet = tone(0.003, 1.5, 440.0);
        chain.process(&mut quiet, 1.0, settings);
        assert!(peak(&quiet[quiet.len() - 4_800..]) < 1e-4);
        let mut voice = tone(0.3, 0.2, 440.0);
        chain.process(&mut voice, 1.0, settings);
        assert!(peak(&voice[4_800..]) > 0.28);
        // A short pause in speech does not close the threshold.
        let mut pause = tone(0.003, 0.2, 440.0);
        chain.process(&mut pause, 1.0, settings);
        assert!(peak(&pause[pause.len() - 480..]) > 0.0028);
    }

    #[test]
    fn gain_works_in_both_directions_and_never_clips() {
        let run = |level: f32, gain_db: f32| {
            let mut s = tone(level, 0.3, 440.0);
            let settings = MicSettings {
                gain_db,
                ..MicSettings::default()
            };
            Chain::new(RATE, 0.0).process(&mut s, 1.0, settings);
            peak(&s)
        };
        assert!((run(0.1, 6.0) - 0.1995).abs() < 0.002);
        assert!((run(0.1, -6.0) - 0.0501).abs() < 0.001);
        assert!(run(0.9, 18.0) <= CEILING + 1e-3);
    }

    #[test]
    fn webrtc_scale_gives_the_same_result() {
        let settings = MicSettings {
            gate_db: Some(-50.0),
            gain_db: 6.0,
            ..MicSettings::default()
        };
        let mut unit = tone(0.2, 0.1, 300.0);
        let mut scaled: Vec<f32> = unit.iter().map(|s| s * 32_768.0).collect();
        Chain::new(RATE, 0.0).process(&mut unit, 1.0, settings);
        Chain::new(RATE, 0.0).process(&mut scaled, 32_768.0, settings);
        assert!(
            unit.iter()
                .zip(&scaled)
                .all(|(a, b)| (a - b / 32_768.0).abs() < 1e-4)
        );
    }

    #[test]
    fn high_pass_removes_hum_and_keeps_voice() {
        let run = |hz: f32| {
            let mut s = tone(0.5, 0.5, hz);
            HighPass::new(RATE).process(&mut s);
            peak(&s[s.len() / 2..])
        };
        assert!(run(30.0) < 0.06);
        assert!(run(1_000.0) > 0.49);
    }

    #[test]
    fn auto_gain_evens_out_voices_and_is_remembered() {
        let settings = MicSettings {
            auto_gain: true,
            ..MicSettings::default()
        };
        let run = |level: f32, start: f32| {
            let mut chain = Chain::new(RATE, start);
            let mut out = 0.0;
            for _ in 0..800 {
                let mut s = tone(level, 0.01, 400.0);
                chain.process(&mut s, 1.0, settings);
                out = peak(&s);
            }
            (to_db(out), chain.auto_db())
        };
        let (quiet, found) = run(0.02, 0.0);
        let (loud, _) = run(0.8, 0.0);
        // A tone's peak is 3 dB above its average volume.
        assert!((quiet - (AUTO_TARGET + 3.0)).abs() < 1.5, "{quiet}");
        assert!((loud - (AUTO_TARGET + 3.0)).abs() < 1.5, "{loud}");
        // With a remembered gain the volume is right at once.
        let mut s = tone(0.02, 0.05, 400.0);
        Chain::new(RATE, found).process(&mut s, 1.0, settings);
        assert!((to_db(peak(&s)) - quiet).abs() < 1.5);
        // Silence does not wind the gain up.
        assert_eq!(run(0.0005, 5.0).1, 5.0);
    }

    #[test]
    fn compressor_narrows_and_limiter_stops() {
        let run = |level: f32, settings: MicSettings| {
            let mut s = tone(level, 0.5, 400.0);
            Chain::new(RATE, 0.0).process(&mut s, 1.0, settings);
            to_db(peak(&s[s.len() / 2..]))
        };
        let comp = MicSettings {
            compress: Some(4.0),
            ..MicSettings::default()
        };
        let spread = run(0.9, comp) - run(0.05, comp);
        assert!(spread < 17.0, "was 25 dB, now {spread}");
        let lim = MicSettings {
            limiter: true,
            ..MicSettings::default()
        };
        assert!(run(0.9, lim) <= to_db(LIMIT) + 0.1);
    }
}
