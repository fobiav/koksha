//! Microphone processing on top of WebRTC: noise removal by a sample, low cut, equalizer, sensitivity threshold, compressor,
//! gain, automatic gain and limiter. Pure sample processing without the system (tested on any platform).

use std::collections::VecDeque;

use super::clicks::Clicks;
use super::filter::{Band, Filters, LowCut};
use super::noise::{Noise, Remover};

/// How many equalizer points there may be.
pub const EQ_MAX: usize = 8;

/// What to do with the microphone sound.
#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct MicSettings {
    /// Remove the recorded noise.
    pub noise: Option<Noise>,
    /// Remove clicks of the mouse and the keyboard.
    pub clicks: bool,
    /// Below this level (dB) the microphone is silent; `None` for no threshold.
    pub gate_db: Option<f32>,
    /// Gain, dB.
    pub gain_db: f32,
    /// Cut low frequencies.
    pub low_cut: Option<LowCut>,
    /// Equalizer points.
    pub eq: [Option<Band>; EQ_MAX],
    /// Keep the voice at one volume; the gain found is remembered.
    pub auto_gain: bool,
    /// What the automatic gain knows about the voice.
    pub voice: VoiceRange,
    /// Compressor strength 1…10; `None` for off.
    pub compress: Option<f32>,
    pub limiter: Option<Limiter>,
}

/// The limiter: never louder than `ceiling_db`, after a loud sound the volume comes back in about
/// `release` seconds.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Limiter {
    pub ceiling_db: f32,
    pub release: f32,
}

/// How a person speaks into this microphone, measured once (see [`voice_level`]).
#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct VoiceRange {
    /// The whisper and the shout, dB; `None` if not measured.
    pub quiet_db: Option<f32>,
    pub loud_db: Option<f32>,
}

/// Volume of the voice in a recording given as volumes of its 10 ms pieces, dB. Pauses do not
/// count. `None`: nobody spoke.
pub fn voice_level(pieces: &[f32]) -> Option<f32> {
    let mut sorted = pieces.to_vec();
    sorted.sort_unstable_by(f32::total_cmp);
    let at = |share: f32| sorted.get((sorted.len() as f32 * share) as usize).copied();
    let (background, top) = (at(0.05)?, at(0.95)?);
    // Even noise has no words and pauses.
    if top < -70.0 || top - background < 6.0 {
        return None;
    }
    let from = (top - 20.0).max((top + background) / 2.0);
    let voice = &sorted[sorted.partition_point(|v| *v < from)..];
    Some(voice.iter().sum::<f32>() / voice.len() as f32)
}

/// Automatic gain: the target volume and the limits, dB.
const AUTO_TARGET: f32 = -20.0;
const AUTO_RANGE: (f32, f32) = (-24.0, 18.0);
/// The most for a measured whisper.
const AUTO_WHISPER: f32 = 26.0;
/// Quieter than this is not speech.
const SPEECH_FLOOR: f32 = -58.0;
/// The background: the lowest it may be, dB, and how fast the guess of it grows, dB per second.
const FLOOR_MIN: f32 = -75.0;
const FLOOR_START: f32 = -50.0;
const FLOOR_UP: f32 = 2.0;
/// A voice is louder than the background by this much, dB…
const VOICE_ABOVE: f32 = 9.0;
/// …for at least this long, seconds: to be raised and to be measured.
const VOICE_OPEN: f32 = 0.025;
const VOICE_LEARN: f32 = 0.06;
/// After the last word the gain stays for this long, seconds, and then goes down by no more than
/// this, dB: a voice must not come and go together with the background.
const VOICE_HOLD: f32 = 1.2;
const PAUSE_DROP: f32 = 10.0;
/// The limiter sees the sound this much ahead, seconds: it turns the volume down smoothly before a
/// loud place instead of cutting the wave.
const LOOKAHEAD: f32 = 0.005;
/// Without the limiter: after gain the sound never gets louder than this (slightly below the
/// maximum, to avoid crackling).
const CEILING: f32 = 0.95;
const RELEASE: f32 = 0.08;
/// How long the threshold stays open after the last loud sound, seconds.
const HOLD: f32 = 0.25;

pub fn from_db(db: f32) -> f32 {
    10f32.powf(db / 20.0)
}

pub fn to_db(level: f32) -> f32 {
    20.0 * level.max(1e-6).log10()
}

/// The automatic gain for a measured voice of this volume, dB.
pub fn gain_for(voice_db: f32) -> f32 {
    (AUTO_TARGET - voice_db).clamp(AUTO_RANGE.0, AUTO_WHISPER)
}

/// Average volume, dB.
fn average_db(samples: &[f32]) -> f32 {
    let power = samples.iter().map(|s| s * s).sum::<f32>() / samples.len().max(1) as f32;
    10.0 * (power + 1e-12).log10()
}

/// Processing state of one sound stream.
#[derive(Debug, Clone)]
pub struct Chain {
    rate: f32,
    noise: Remover,
    clicks: Clicks,
    filters: Filters,
    /// The loudest sample after the filters, before the threshold.
    peak: f32,
    /// Average volume of the last chunk at the same place, dB.
    level_db: f32,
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
    /// Background noise, dB; how long the sound has been louder than it and how long the gain
    /// still stays, seconds.
    floor_db: f32,
    loud: f32,
    speaking: f32,
    /// The automatic gain has heard something already.
    started: bool,
    auto_now: f32,
    limiter: Lookahead,
}

impl Chain {
    /// `auto_db` is the gain found for this microphone earlier.
    pub fn new(rate: u32, auto_db: f32) -> Self {
        let rate = rate.max(8_000);
        let auto_db = auto_db.clamp(AUTO_RANGE.0, AUTO_WHISPER);
        Self {
            rate: rate as f32,
            noise: Remover::new(rate as f32),
            clicks: Clicks::new(),
            filters: Filters::new(rate as f32),
            peak: 0.0,
            level_db: -120.0,
            envelope: 0.0,
            open: 1.0,
            hold: 0.0,
            comp_level: 0.0,
            comp_db: 0.0,
            auto_db,
            speech_db: None,
            heard: 0,
            floor_db: FLOOR_START,
            loud: 0.0,
            speaking: 0.0,
            started: false,
            auto_now: from_db(auto_db.min(0.0)),
            limiter: Lookahead::new(rate as f32),
        }
    }

    /// The automatic gain found, dB.
    pub fn auto_db(&self) -> f32 {
        self.auto_db
    }

    /// The loudest sample of the last chunk after the filters: what the threshold compares with.
    pub fn peak(&self) -> f32 {
        self.peak
    }

    /// Average volume of the last chunk after the filters, dB.
    pub fn level_db(&self) -> f32 {
        self.level_db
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
        // First: the sample is of the untouched sound.
        self.noise.process(samples, settings.noise);
        self.clicks.process(samples, self.rate, settings.clicks);
        // Before the threshold: noise that is cut out must not open it.
        self.filters.set(settings.low_cut, &settings.eq);
        self.filters.process(samples);
        self.peak = samples.iter().fold(0.0, |m, s| m.max(s.abs()));
        self.level_db = average_db(samples);
        self.gate(samples, settings.gate_db.map(from_db));
        if let Some(amount) = settings.compress {
            self.compress(samples, amount.clamp(1.0, 10.0));
        }
        let gain = from_db(settings.gain_db);
        for s in samples.iter_mut() {
            *s *= gain;
        }
        if settings.auto_gain {
            // The voice was measured before the gain.
            let voice = VoiceRange {
                quiet_db: settings.voice.quiet_db.map(|v| v + settings.gain_db),
                loud_db: settings.voice.loud_db.map(|v| v + settings.gain_db),
            };
            self.auto(samples, settings.gate_db, voice);
        }
        // Gain and raised frequencies must not crackle even without the limiter.
        let raised = gain > 1.0
            || settings.auto_gain
            || settings.eq.iter().flatten().any(|b| b.gain_db > 0.0);
        let (ceiling, release) = match settings.limiter {
            Some(l) => (Some(from_db(l.ceiling_db.min(0.0))), l.release.max(0.005)),
            None => (raised.then_some(CEILING), RELEASE),
        };
        self.limit(samples, ceiling, release);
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

    /// How long (seconds) the sound has been clearly louder than the background. Clicks are short
    /// and the noise of a room is even, so neither counts as a voice.
    fn voice(&mut self, db: f32, seconds: f32) -> f32 {
        let step = if db < self.floor_db {
            (db - self.floor_db) * (seconds / 0.05).min(1.0)
        } else {
            // Speech has pauses, noise does not.
            (db - self.floor_db).min(FLOOR_UP * seconds)
        };
        self.floor_db = (self.floor_db + step).max(FLOOR_MIN);
        if db > self.floor_db + VOICE_ABOVE {
            self.loud += seconds;
        } else {
            self.loud = 0.0;
        }
        self.loud
    }

    /// Adjusts to speech once per chunk (10 ms): raises quiet people smoothly, lowers loud ones
    /// quickly. Between words the background is not raised.
    fn auto(&mut self, samples: &mut [f32], gate_db: Option<f32>, range: VoiceRange) {
        if samples.is_empty() {
            return;
        }
        let seconds = samples.len() as f32 / self.rate;
        let db = average_db(samples);
        if let Some(quiet) = range.quiet_db
            && !self.started
        {
            // A quiet microphone: the very first word is louder than the background too.
            self.floor_db = FLOOR_START.min(quiet - 6.0);
        }
        self.started = true;
        let voice = self.voice(db, seconds);
        // Quieter than the whisper nobody speaks.
        let floor = range.quiet_db.map_or(SPEECH_FLOOR, |q| q - 8.0);
        let audible = db >= floor.max(gate_db.map_or(floor, |g| g - 6.0));
        // Neither the whisper nor the shout needs more than this.
        let lowest = range.loud_db.map_or(AUTO_RANGE.0, |v| {
            (AUTO_TARGET - v - 3.0).clamp(AUTO_RANGE.0, 0.0)
        });
        let highest = range.quiet_db.map_or(AUTO_RANGE.1, |v| {
            (AUTO_TARGET - v + 3.0).clamp(0.0, AUTO_WHISPER)
        });
        if audible && voice >= VOICE_LEARN {
            // The numbers are for 100 ms, chunks here are shorter.
            let part = seconds / 0.1;
            let known = self.speech_db.unwrap_or(db);
            let mut level = known + (db - known) * (0.08 * part);
            if db + self.auto_db > AUTO_TARGET + 8.0 {
                level = level.max(db - 4.0);
            }
            self.speech_db = Some(level);
            self.heard = self.heard.saturating_add(1);
            let want = (AUTO_TARGET - level).clamp(lowest, highest);
            // A new microphone (the first 4 s of speech) adjusts faster.
            let up = if self.auto_db == 0.0 || self.heard < 400 {
                1.5
            } else if range.quiet_db.is_some() {
                // The whisper is known, noise will not be taken for it.
                0.6
            } else {
                0.25
            };
            let down = if want < self.auto_db - 3.0 { 2.0 } else { 0.5 };
            self.auto_db += (want - self.auto_db).clamp(-down * part, up * part);
        }
        if audible && voice >= VOICE_OPEN {
            self.speaking = VOICE_HOLD;
        } else {
            self.speaking = (self.speaking - seconds).max(0.0);
        }
        let target = if self.speaking > 0.0 {
            self.auto_db
        } else {
            // In a pause.
            (self.auto_db - PAUSE_DROP).max(self.auto_db.min(0.0))
        };
        let target = from_db(target);
        let k = self.step(if self.speaking > 0.0 { 0.03 } else { 0.4 });
        for s in samples {
            self.auto_now += k * (target - self.auto_now);
            *s *= self.auto_now;
        }
    }

    fn limit(&mut self, samples: &mut [f32], ceiling: Option<f32>, release: f32) {
        let Some(ceiling) = ceiling else {
            self.limiter.reset();
            return;
        };
        let recover = self.step(release);
        for s in samples {
            *s = self.limiter.next(*s, ceiling, recover);
        }
    }
}

/// Keeps the sound under the ceiling. The gain of every sample is the average of the lowest gains
/// around it, so it changes smoothly and is never above what the sample needs.
#[derive(Debug, Clone)]
struct Lookahead {
    size: usize,
    sound: VecDeque<f32>,
    /// Gains that may still be the lowest in the window, with the numbers of their samples.
    lowest: VecDeque<(u64, f32)>,
    /// The last gains and their sum.
    gains: VecDeque<f32>,
    sum: f64,
    gain: f32,
    count: u64,
}

impl Lookahead {
    fn new(rate: f32) -> Self {
        let size = ((rate * LOOKAHEAD) as usize).max(1);
        Self {
            size,
            sound: vec![0.0; size].into(),
            lowest: VecDeque::with_capacity(size + 2),
            gains: vec![1.0; size].into(),
            sum: size as f64,
            gain: 1.0,
            count: 0,
        }
    }

    fn reset(&mut self) {
        if self.count > 0 {
            *self = Self::new(self.size as f32 / LOOKAHEAD);
        }
    }

    /// Takes a sample and gives the one that came [`LOOKAHEAD`] earlier.
    fn next(&mut self, sample: f32, ceiling: f32, recover: f32) -> f32 {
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
        self.gain = (self.gain + recover * (1.0 - self.gain)).min(lowest);
        self.gains.push_back(self.gain);
        self.sum += f64::from(self.gain) - f64::from(self.gains.pop_front().unwrap_or(1.0));
        self.sound.push_back(sample);
        let sound = self.sound.pop_front().unwrap_or(0.0);
        // The rounding of the sum must not let anything over the ceiling.
        (sound * (self.sum / self.size as f64) as f32).clamp(-ceiling, ceiling)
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
    fn cut_noise_does_not_open_the_threshold() {
        let mut settings = MicSettings {
            gate_db: Some(-40.0),
            ..MicSettings::default()
        };
        let run = |settings: MicSettings| {
            let mut chain = Chain::new(RATE, 0.0);
            let mut hum = tone(0.05, 1.5, 200.0);
            chain.process(&mut hum, 1.0, settings);
            peak(&hum[hum.len() - 4_800..])
        };
        assert!(run(settings) > 0.045);
        settings.eq[0] = Some(Band {
            hz: 200.0,
            gain_db: -36.0,
            q: 4.0,
        });
        assert!(run(settings) < 1e-4);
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
            for i in 0..1_000 {
                // Words with pauses, like speech.
                let word = i % 50 < 40;
                let mut s = tone(if word { level } else { 0.0 }, 0.01, 400.0);
                chain.process(&mut s, 1.0, settings);
                if i % 50 == 39 {
                    out = peak(&s);
                }
            }
            (to_db(out), chain.auto_db())
        };
        let (quiet, found) = run(0.02, 0.0);
        let (loud, _) = run(0.8, 0.0);
        // A tone's peak is 3 dB above its average volume.
        assert!((quiet - (AUTO_TARGET + 3.0)).abs() < 1.5, "{quiet}");
        assert!((loud - (AUTO_TARGET + 3.0)).abs() < 1.5, "{loud}");
        // With a remembered gain the volume is right at once.
        let mut s = tone(0.02, 0.2, 400.0);
        let mut chain = Chain::new(RATE, found);
        for part in s.chunks_mut(480) {
            chain.process(part, 1.0, settings);
        }
        assert!((to_db(peak(&s[7_200..])) - quiet).abs() < 1.5);
        // Silence does not wind the gain up.
        assert_eq!(run(0.0005, 5.0).1, 5.0);
    }

    #[test]
    fn auto_gain_leaves_background_and_clicks_alone() {
        let settings = MicSettings {
            auto_gain: true,
            ..MicSettings::default()
        };
        for start in [0.0, 15.0] {
            let mut chain = Chain::new(RATE, start);
            let mut out = 0.0;
            // Hum at -45 dB, a click of 20 ms every half a second, for 30 seconds.
            for i in 0..3_000 {
                let click = i % 50 < 2;
                let mut s = tone(if click { 0.1 } else { 0.008 }, 0.01, 400.0);
                chain.process(&mut s, 1.0, settings);
                if !click {
                    out = peak(&s);
                }
            }
            assert_eq!(chain.auto_db(), start);
            let raised = to_db(out / 0.008);
            assert!(raised < (start - PAUSE_DROP).max(0.0) + 0.5, "{raised}");
        }
    }

    #[test]
    fn measured_voice_sets_the_limits_of_the_gain() {
        let run = |level: f32, voice: VoiceRange| {
            let settings = MicSettings {
                auto_gain: true,
                voice,
                ..MicSettings::default()
            };
            let mut chain = Chain::new(RATE, 0.0);
            for i in 0..1_000 {
                let mut s = tone(if i % 50 < 40 { level } else { 0.0 }, 0.01, 400.0);
                chain.process(&mut s, 1.0, settings);
            }
            chain.auto_db()
        };
        let known = |quiet: f32| VoiceRange {
            quiet_db: Some(quiet),
            loud_db: None,
        };
        // A whisper of -48 dB: without the measurement the gain stops at 18.
        assert!((run(0.0056, VoiceRange::default()) - 18.0).abs() < 0.1);
        assert!((run(0.0056, known(-48.0)) - AUTO_WHISPER).abs() < 1.0);
        // Quieter than the measured whisper is not a voice.
        assert_eq!(run(0.0056, known(-35.0)), 0.0);
    }

    #[test]
    fn voice_level_ignores_pauses_and_needs_words() {
        let speech: Vec<f32> = (0..800)
            .map(|i| {
                if i % 50 < 35 {
                    -30.0 + (i % 5) as f32
                } else {
                    -65.0
                }
            })
            .collect();
        assert!(voice_level(&speech).is_some_and(|v| (v + 28.0).abs() < 0.5));
        assert!(voice_level(&[-50.0; 500]).is_none());
        assert!(voice_level(&[-90.0; 500]).is_none());
        assert!(voice_level(&[]).is_none());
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
        for ceiling_db in [-6.0, -18.0] {
            let lim = MicSettings {
                limiter: Some(Limiter {
                    ceiling_db,
                    release: 0.08,
                }),
                ..MicSettings::default()
            };
            assert!((run(0.9, lim) - ceiling_db).abs() < 0.1);
        }
    }

    #[test]
    fn limiter_release_sets_how_fast_the_volume_comes_back() {
        let run = |release: f32| {
            let settings = MicSettings {
                limiter: Some(Limiter {
                    ceiling_db: -20.0,
                    release,
                }),
                ..MicSettings::default()
            };
            let mut chain = Chain::new(RATE, 0.0);
            chain.process(&mut tone(1.0, 0.1, 400.0), 1.0, settings);
            let mut quiet = tone(0.05, 0.1, 400.0);
            chain.process(&mut quiet, 1.0, settings);
            peak(&quiet[quiet.len() - 480..])
        };
        assert!(run(0.02) > 0.049);
        assert!(run(1.0) < 0.02);
    }

    /// How much of the sound is not the tone itself, dB.
    fn distortion(sound: &[f32], hz: f32) -> f32 {
        let (mut re, mut im, mut power) = (0.0f64, 0.0f64, 0.0f64);
        for (i, s) in sound.iter().enumerate() {
            let (sin, cos) =
                (2.0 * std::f64::consts::PI * f64::from(hz) * i as f64 / f64::from(RATE)).sin_cos();
            re += f64::from(*s) * cos;
            im += f64::from(*s) * sin;
            power += f64::from(*s).powi(2);
        }
        let n = sound.len() as f64;
        let tone = 2.0 * (re * re + im * im) / (n * n);
        (10.0 * ((power / n - tone).max(1e-15) / tone).log10()) as f32
    }

    #[test]
    fn loud_voice_does_not_crackle() {
        let settings = MicSettings {
            gain_db: 12.0,
            limiter: Some(Limiter {
                ceiling_db: -3.0,
                release: 0.08,
            }),
            ..MicSettings::default()
        };
        for hz in [100.0, 200.0, 1_000.0] {
            let mut s = tone(0.8, 1.0, hz);
            Chain::new(RATE, 0.0).process(&mut s, 1.0, settings);
            assert!(peak(&s) <= from_db(-3.0) + 1e-4);
            let d = distortion(&s[24_000..], hz);
            assert!(d < -38.0, "{hz} Hz: {d} dB");
        }
    }

    #[test]
    fn very_quiet_and_very_loud_microphones_come_out_alike() {
        let run = |voice_db: f32| {
            let peak_db = voice_db + 3.0;
            let settings = MicSettings {
                auto_gain: true,
                voice: VoiceRange {
                    quiet_db: Some(voice_db - 12.0),
                    loud_db: Some((voice_db + 12.0).min(-3.0)),
                },
                ..MicSettings::default()
            };
            let mut chain = Chain::new(RATE, gain_for(voice_db));
            let mut out = Vec::new();
            for i in 0..1_000 {
                let level = if i % 50 < 40 { from_db(peak_db) } else { 0.0 };
                let mut s = tone(level, 0.01, 400.0);
                chain.process(&mut s, 1.0, settings);
                if i % 50 == 30 {
                    out.push(to_db(peak(&s)));
                }
            }
            out
        };
        for voice_db in [-46.0, -40.0, -25.0, -10.0, -5.0] {
            // From the first word on and to the end.
            for level in run(voice_db) {
                assert!(
                    (level - (AUTO_TARGET + 3.0)).abs() < 2.0,
                    "a voice of {voice_db}: {level}"
                );
            }
        }
    }
}
