//! The modules for those who tune the microphone themselves: cut tops, low cut, noise removal by a
//! sample, clicks, equalizer, gate, gain, automatic gain, compressor, de-esser and limiter. Pure
//! sample processing without the system (tested on any platform).
//!
//! Every module is a plugin of a channel strip: it can be off, has its own numbers in the usual units
//! and shows in [`Meters`] what it is doing. The neural cleaning stands between two [`Chain`]s, see
//! [`super::whole`].

use std::collections::VecDeque;

use koksha_voice::declip::Declip;
use koksha_voice::voice::Settings as Voice;

use super::clicks::Clicks;
use super::deess::{DeEss, DeEsser};
use super::filter::{Band, Filters, LowCut, response};
use super::noise::{self, Noise, Remover};

/// How many equalizer points there may be.
pub const EQ_MAX: usize = 8;

/// What the person puts in the order they like.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Module {
    Noise,
    Eq,
    /// The neural cleaning, clicks and the volume: one block.
    Voice,
    Gate,
    DeEss,
    Compressor,
}

/// The sample of the noise is of the untouched sound, so it is the first.
pub const ORDER: [Module; 6] = [
    Module::Noise,
    Module::Eq,
    Module::Voice,
    Module::Gate,
    Module::DeEss,
    Module::Compressor,
];

/// What to do with the microphone sound.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MicSettings {
    pub order: [Module; 6],
    /// The neural cleaning and what comes with it; `None`: the sound does not go through it.
    pub voice: Option<Voice>,
    /// Draw the tops of the wave that the microphone has cut off, before everything else. `voice`
    /// can do it by itself.
    pub declip: bool,
    /// Cut low frequencies, before everything that can be moved.
    pub low_cut: Option<LowCut>,
    /// Remove the recorded noise.
    pub noise: Option<Noise>,
    /// Remove clicks of the mouse and the keyboard without the network.
    pub clicks: bool,
    /// Equalizer points.
    pub eq: [Option<Band>; EQ_MAX],
    pub gate: Option<Gate>,
    /// Gain, dB; on top of the automatic one.
    pub gain_db: f32,
    /// Keep the voice at one volume by the measured voices; the gain found is remembered.
    pub auto_gain: bool,
    /// What the automatic gain knows about the voice.
    pub range: VoiceRange,
    pub compressor: Option<Compressor>,
    pub deess: Option<DeEss>,
    pub limiter: Option<Limiter>,
}

impl MicSettings {
    /// The sound as it is.
    pub const NOTHING: Self = Self {
        order: ORDER,
        voice: None,
        declip: false,
        low_cut: None,
        noise: None,
        clicks: false,
        eq: [None; EQ_MAX],
        gate: None,
        gain_db: 0.0,
        auto_gain: false,
        range: VoiceRange {
            quiet_db: None,
            normal_db: None,
            loud_db: None,
        },
        compressor: None,
        deess: None,
        limiter: None,
    };

    /// Whether the limiter works: gain and raised frequencies must not crackle even when it is
    /// turned off.
    fn limited(&self) -> bool {
        self.limiter.is_some()
            || self.declip
            || self.gain_db > 0.0
            || self.auto_gain
            || self.compressor.is_some_and(|c| c.makeup_db > 0.0)
            || self.eq.iter().flatten().any(|b| b.gain_db > 0.0)
    }

    fn has(&self, step: Step) -> bool {
        match step {
            Step::Declip => self.declip,
            Step::LowCut => self.low_cut.is_some(),
            Step::Noise => self.noise.is_some(),
            Step::Eq => self.eq.iter().any(Option::is_some),
            Step::Clicks => self.clicks,
            Step::Auto => self.auto_gain,
            Step::Gain => self.gain_db != 0.0,
            Step::Gate => self.gate.is_some(),
            Step::DeEss => self.deess.is_some(),
            Step::Compressor => self.compressor.is_some(),
            Step::Limiter => self.limited(),
        }
    }
}

impl Default for MicSettings {
    fn default() -> Self {
        Self::NOTHING
    }
}

/// One thing done to the sound.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Step {
    Declip,
    LowCut,
    Noise,
    Clicks,
    Eq,
    Gate,
    Auto,
    Gain,
    DeEss,
    Compressor,
    Limiter,
}

/// What is done on one side of the neural cleaning.
#[derive(Debug, Clone, PartialEq)]
pub struct Part {
    steps: Vec<Step>,
    settings: MicSettings,
    /// The gate comes before the automatic gain, which then knows where silence begins.
    gate_first: bool,
}

impl Part {
    /// Before the cleaning and after it.
    pub fn both(settings: &MicSettings) -> [Self; 2] {
        let at = |m: Module| settings.order.iter().position(|o| *o == m).unwrap_or(0);
        let middle = at(Module::Voice);
        let mut settings = *settings;
        if let Some(noise) = &mut settings.noise {
            // The sample was taken from the untouched sound, here it has been through the filters.
            let eq = if at(Module::Eq) < at(Module::Noise) {
                settings.eq
            } else {
                [None; EQ_MAX]
            };
            if settings.low_cut.is_some() || eq.iter().any(Option::is_some) {
                let change = response(settings.low_cut, &eq, &noise::frequencies());
                for (s, db) in noise.sample.iter_mut().zip(change) {
                    *s += db;
                }
            }
        }
        let steps = |modules: &[Module]| {
            modules
                .iter()
                .filter_map(|m| match m {
                    Module::Noise => Some(Step::Noise),
                    Module::Eq => Some(Step::Eq),
                    Module::Voice => None,
                    Module::Gate => Some(Step::Gate),
                    Module::DeEss => Some(Step::DeEss),
                    Module::Compressor => Some(Step::Compressor),
                })
                .collect::<Vec<_>>()
        };
        let part = |all: Vec<Step>| Self {
            steps: all.into_iter().filter(|s| settings.has(*s)).collect(),
            settings,
            gate_first: at(Module::Gate) < middle,
        };
        [
            part(
                [Step::Declip, Step::LowCut]
                    .into_iter()
                    .chain(steps(&settings.order[..middle]))
                    .chain([Step::Clicks])
                    .collect(),
            ),
            part(
                [Step::Auto, Step::Gain]
                    .into_iter()
                    .chain(steps(&settings.order[middle..]))
                    .chain([Step::Limiter])
                    .collect(),
            ),
        ]
    }

    pub fn gates(&self) -> bool {
        self.steps.contains(&Step::Gate)
    }

    /// Which modules work; the low cut of another slope is another module.
    fn modules(&self) -> (&[Step], Option<u32>, [bool; EQ_MAX]) {
        (
            &self.steps,
            self.settings.low_cut.map(|c| c.slope),
            self.settings.eq.map(|b| b.is_some()),
        )
    }

    /// How much later the sound comes out, seconds.
    pub fn delay(&self, rate: u32) -> f32 {
        self.steps
            .iter()
            .map(|s| match s {
                Step::Declip => Declip::new(rate).delay() as f32 / rate as f32,
                Step::Noise => Remover::delay(rate as f32),
                Step::Clicks => Clicks::DELAY,
                Step::Limiter => LOOKAHEAD,
                _ => 0.0,
            })
            .sum()
    }
}

/// The gate: below the threshold the microphone gets quieter by `reduce_db`, `hold` seconds after the
/// last loud sound and over `release` seconds.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Gate {
    pub threshold_db: f32,
    pub reduce_db: f32,
    pub hold: f32,
    pub release: f32,
}

impl Gate {
    /// From here on it is silence, dB.
    pub const SILENT: f32 = 60.0;
}

/// The compressor: `ratio` dB above the threshold become one. It takes `attack` seconds to turn the
/// volume down and `release` seconds to bring it back, starts smoothly over `knee_db` around the
/// threshold, and then everything gets louder by `makeup_db`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Compressor {
    pub threshold_db: f32,
    pub ratio: f32,
    pub attack: f32,
    pub release: f32,
    pub knee_db: f32,
    pub makeup_db: f32,
}

impl Compressor {
    /// How the volume of a sound changes, dB (without the makeup).
    pub fn change(&self, level_db: f32) -> f32 {
        let slope = 1.0 / self.ratio.max(1.0) - 1.0;
        let over = level_db - self.threshold_db;
        let knee = self.knee_db.max(0.0);
        if over * 2.0 <= -knee {
            0.0
        } else if over * 2.0 < knee {
            slope * (over + knee / 2.0).powi(2) / (2.0 * knee)
        } else {
            slope * over
        }
    }
}

/// What the modules do right now, dB: volumes are peaks, changes are 0 or less except the automatic
/// gain.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Meters {
    pub input: f32,
    pub output: f32,
    pub gate: f32,
    pub auto_gain: f32,
    pub deess: f32,
    /// What comes to the compressor.
    pub compressor_input: f32,
    pub compressor: f32,
    pub limiter: f32,
}

impl Meters {
    pub const SILENCE: Self = Self {
        input: -120.0,
        output: -120.0,
        gate: 0.0,
        auto_gain: 0.0,
        deess: 0.0,
        compressor_input: -120.0,
        compressor: 0.0,
        limiter: 0.0,
    };

    /// What two chains do one after another.
    pub fn then(&self, next: &Self) -> Self {
        Self {
            input: self.input,
            output: next.output,
            gate: self.gate + next.gate,
            auto_gain: self.auto_gain + next.auto_gain,
            deess: self.deess + next.deess,
            compressor_input: self.compressor_input.max(next.compressor_input),
            compressor: self.compressor + next.compressor,
            limiter: self.limiter + next.limiter,
        }
    }

    /// The strongest of both: chunks are shorter than the time between two looks.
    pub fn join(&mut self, new: &Self) {
        self.input = self.input.max(new.input);
        self.output = self.output.max(new.output);
        // Open is what matters, not how deep it was closed in between.
        self.gate = new.gate;
        self.auto_gain = new.auto_gain;
        self.deess = self.deess.min(new.deess);
        self.compressor_input = self.compressor_input.max(new.compressor_input);
        self.compressor = self.compressor.min(new.compressor);
        self.limiter = self.limiter.min(new.limiter);
    }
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
    /// The whisper, the usual voice and the shout, dB; `None` if not measured.
    pub quiet_db: Option<f32>,
    pub normal_db: Option<f32>,
    pub loud_db: Option<f32>,
}

impl VoiceRange {
    /// The measured voice nearest to this volume. A person stays with the `current` one until
    /// another is clearly nearer.
    fn nearest(self, db: f32, current: Option<f32>) -> Option<f32> {
        /// How much nearer, dB.
        const CLEARLY: f32 = 3.0;

        let away = |v: f32| (v - db).abs() - if current == Some(v) { CLEARLY } else { 0.0 };
        [self.quiet_db, self.normal_db, self.loud_db]
            .into_iter()
            .flatten()
            .min_by(|a, b| away(*a).total_cmp(&away(*b)))
    }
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

/// Automatic gain: the target volume and the limits, dB. A loud microphone may need to go down more
/// than a quiet one up.
pub const AUTO_TARGET: f32 = -23.5;
const AUTO_RANGE: (f32, f32) = (-36.0, 18.0);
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
/// This much louder than the target is more than a voice does by itself, dB.
const LOUD: f32 = 9.0;
/// Measured voices: another one is recognised by the volume averaged over this time, seconds, that
/// stays near it for at least this long. The end of a phrase is quiet too, so a whisper needs
/// more time than a shout. Then the gain moves at once: dB per 100 ms.
const NEAR: f32 = 0.12;
const QUIETER_AFTER: f32 = 0.35;
const LOUDER_AFTER: f32 = 0.05;
const JUMP: f32 = 5.0;
/// The limiter sees the sound this much ahead, seconds: it turns the volume down smoothly before a
/// loud place instead of cutting the wave.
const LOOKAHEAD: f32 = 0.005;
/// Without the limiter: after gain the sound never gets louder than this (slightly below the
/// maximum, to avoid crackling).
const CEILING: f32 = 0.95;
const RELEASE: f32 = 0.08;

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

/// The loudest sample.
fn peak_of(samples: &[f32]) -> f32 {
    samples.iter().fold(0.0, |m, s| m.max(s.abs()))
}

/// Average volume, dB.
fn average_db(samples: &[f32]) -> f32 {
    let power = samples.iter().map(|s| s * s).sum::<f32>() / samples.len().max(1) as f32;
    10.0 * (power + 1e-12).log10()
}

/// Processing state of one sound stream. New settings take over smoothly: the sound goes through the
/// old ones and the new ones at once, so it neither breaks nor clicks while a slider is dragged.
#[derive(Debug, Clone)]
pub struct Chain {
    line: Line,
    /// Nothing before the first sound.
    part: Option<Part>,
    old: Option<Box<Old>>,
}

/// The settings being left.
#[derive(Debug, Clone)]
struct Old {
    line: Line,
    part: Part,
    sound: Vec<f32>,
    /// Samples until the new sound is ready, and then until the old one is gone.
    wait: usize,
    left: usize,
    fade: f32,
}

impl Chain {
    /// The old sound turns into the new one over this time, seconds.
    const FADE: f32 = 0.01;
    /// A module that has just been switched on listens to the voice first, seconds.
    const WARM_UP: f32 = 0.1;

    /// `auto_db` is the gain found for this microphone earlier.
    pub fn new(rate: u32, auto_db: f32) -> Self {
        Self {
            line: Line::new(rate, auto_db),
            part: None,
            old: None,
        }
    }

    /// The automatic gain found, dB.
    pub fn auto_db(&self) -> f32 {
        self.line.auto_db
    }

    /// The gain is known already; what has been heard no longer counts.
    pub fn set_auto_db(&mut self, db: f32) {
        self.line.auto_db = db.clamp(AUTO_RANGE.0, AUTO_WHISPER);
        self.line.speech_db = None;
        self.line.heard = 0;
    }

    /// What the modules did with the last chunk.
    pub fn meters(&self) -> &Meters {
        &self.line.meters
    }

    /// The loudest sample of the last chunk where the gate compares it with its threshold, without a
    /// gate at the end.
    pub fn peak(&self) -> f32 {
        self.line.peak
    }

    /// Average volume of the last chunk at the same place, dB.
    pub fn level_db(&self) -> f32 {
        self.line.level_db
    }

    /// Process samples in place, full scale is 1.
    pub fn process(&mut self, samples: &mut [f32], wanted: &Part) {
        match &self.part {
            // One change at a time: the newest settings wait for a moment.
            Some(now) if self.old.is_some() || now == wanted => {}
            Some(now) => {
                self.old = Some(Box::new(self.leave(now.clone(), wanted)));
                self.part = Some(wanted.clone());
            }
            None => self.part = Some(wanted.clone()),
        }
        let Some(now) = &self.part else { return };
        let Some(old) = &mut self.old else {
            return self.line.process(samples, now);
        };
        old.sound.clear();
        old.sound.extend_from_slice(samples);
        old.line.process(&mut old.sound, &old.part);
        self.line.process(samples, now);
        for (s, before) in samples.iter_mut().zip(&old.sound) {
            if old.wait > 0 {
                old.wait -= 1;
                *s = *before;
            } else if old.left > 0 {
                old.left -= 1;
                *s += (*before - *s) * (old.left as f32 / old.fade);
            }
        }
        if old.left == 0 {
            self.old = None;
        }
    }

    fn leave(&self, part: Part, new: &Part) -> Old {
        let rate = self.line.rate;
        let wait = if new.modules() != part.modules() {
            new.delay(rate as u32) + Self::WARM_UP
        } else if new.steps.contains(&Step::Limiter) {
            // The limiter holds the sound: the change comes out of it later.
            LOOKAHEAD
        } else {
            0.0
        };
        let fade = (rate * Self::FADE).max(1.0);
        Old {
            line: self.line.clone(),
            part,
            sound: Vec::new(),
            wait: (rate * wait) as usize,
            left: fade as usize,
            fade,
        }
    }
}

/// The modules one after another and their state.
#[derive(Debug, Clone)]
struct Line {
    rate: f32,
    declip: Declip,
    low_cut: Filters,
    noise: Remover,
    clicks: Clicks,
    eq: Filters,
    /// See [`Chain::peak`].
    peak: f32,
    /// Average volume of the last chunk at the same place, dB.
    level_db: f32,
    envelope: f32,
    open: f32,
    hold: f32,
    /// Attenuation of the compressor, dB (0 or more): it remembers the loudest moments, and the
    /// sound follows it smoothly.
    comp_held: f32,
    comp_db: f32,
    /// By how much it lifts quiet sounds, dB.
    makeup_db: f32,
    auto_db: f32,
    /// Average speech volume; `None` if nothing heard yet.
    speech_db: Option<f32>,
    /// Volume of the last moments of speech; the measured voice the gain is set for, the one that
    /// seems to be used now and for how long, seconds; the gain is on its way to it.
    near_db: Option<f32>,
    voice_db: Option<f32>,
    other_db: (Option<f32>, f32),
    jumping: bool,
    heard: u32,
    /// Background noise, dB; how long the sound has been louder than it and how long the gain
    /// still stays, seconds.
    floor_db: f32,
    loud: f32,
    speaking: f32,
    /// The automatic gain has heard something already.
    started: bool,
    auto_now: f32,
    deess: DeEsser,
    limiter: Lookahead,
    meters: Meters,
}

impl Line {
    /// `auto_db` is the gain found for this microphone earlier.
    fn new(rate: u32, auto_db: f32) -> Self {
        let rate = rate.max(8_000);
        let auto_db = auto_db.clamp(AUTO_RANGE.0, AUTO_WHISPER);
        Self {
            rate: rate as f32,
            declip: Declip::new(rate),
            low_cut: Filters::new(rate as f32),
            noise: Remover::new(rate as f32),
            clicks: Clicks::new(),
            eq: Filters::new(rate as f32),
            peak: 0.0,
            level_db: -120.0,
            envelope: 0.0,
            open: 1.0,
            hold: 0.0,
            comp_held: 0.0,
            comp_db: 0.0,
            makeup_db: 0.0,
            auto_db,
            speech_db: None,
            near_db: None,
            voice_db: None,
            other_db: (None, 0.0),
            jumping: false,
            heard: 0,
            floor_db: FLOOR_START,
            loud: 0.0,
            speaking: 0.0,
            started: false,
            auto_now: from_db(auto_db.min(0.0)),
            deess: DeEsser::new(rate as f32),
            limiter: Lookahead::new(rate as f32),
            meters: Meters::SILENCE,
        }
    }

    /// Fraction of the way to the target per sample with the time constant `seconds`.
    fn step(&self, seconds: f32) -> f32 {
        1.0 - (-1.0 / (self.rate * seconds)).exp()
    }

    fn process(&mut self, samples: &mut [f32], part: &Part) {
        let settings = &part.settings;
        let on = |step: Step| part.steps.contains(&step);
        self.meters = Meters {
            input: to_db(peak_of(samples)),
            ..Meters::SILENCE
        };
        // A module that is off forgets what it has heard.
        if !on(Step::Noise) {
            self.noise.process(samples, None);
        }
        if !on(Step::Clicks) {
            self.clicks.process(samples, self.rate, false);
        }
        if !on(Step::DeEss) {
            self.deess.process(samples, None);
        }
        if !on(Step::Limiter) {
            self.limiter.reset();
        }
        self.makeup_db = match settings.compressor {
            Some(c) if on(Step::Compressor) => c.makeup_db,
            _ => 0.0,
        };
        for step in &part.steps {
            match step {
                Step::Declip => samples.iter_mut().for_each(|s| *s = self.declip.next(*s)),
                Step::LowCut => {
                    self.low_cut.set(settings.low_cut, &[None; EQ_MAX]);
                    self.low_cut.process(samples);
                }
                Step::Noise => self.noise.process(samples, settings.noise),
                Step::Clicks => self.clicks.process(samples, self.rate, true),
                Step::Eq => {
                    self.eq.set(None, &settings.eq);
                    self.eq.process(samples);
                }
                Step::Gate => {
                    self.measure(samples);
                    if let Some(gate) = settings.gate {
                        self.gate(samples, gate);
                    }
                    self.meters.gate = to_db(self.open);
                }
                Step::Auto => {
                    let gate = settings.gate.filter(|_| part.gate_first);
                    self.auto(samples, gate.map(|g| g.threshold_db), settings.range);
                    self.meters.auto_gain = to_db(self.auto_now);
                }
                Step::Gain => {
                    let gain = from_db(settings.gain_db);
                    samples.iter_mut().for_each(|s| *s *= gain);
                }
                Step::DeEss => self.meters.deess = self.deess.process(samples, settings.deess),
                Step::Compressor => {
                    if let Some(c) = settings.compressor {
                        self.meters.compressor_input = to_db(peak_of(samples));
                        self.meters.compressor = self.compress(samples, c);
                    }
                }
                Step::Limiter => {
                    let (ceiling, release) = settings.limiter.map_or((CEILING, RELEASE), |l| {
                        (from_db(l.ceiling_db.min(0.0)), l.release.max(0.005))
                    });
                    self.meters.limiter = self.limit(samples, ceiling, release);
                }
            }
        }
        if !on(Step::Gate) {
            self.measure(samples);
        }
        self.meters.output = to_db(peak_of(samples));
    }

    fn measure(&mut self, samples: &[f32]) {
        self.peak = peak_of(samples);
        self.level_db = average_db(samples);
    }

    fn gate(&mut self, samples: &mut [f32], gate: Gate) {
        let (env_up, env_down) = (self.step(0.004), self.step(0.06));
        let (attack, release) = (self.step(0.003), self.step(gate.release.max(0.005)));
        let threshold = from_db(gate.threshold_db);
        let hold = self.rate * gate.hold.max(0.0);
        // As good as silence: to the very end.
        let closed = if gate.reduce_db >= Gate::SILENT {
            0.0
        } else {
            from_db(-gate.reduce_db.max(0.0))
        };
        for s in samples {
            let level = s.abs();
            let k = if level > self.envelope {
                env_up
            } else {
                env_down
            };
            self.envelope += k * (level - self.envelope);
            let target = if self.envelope > threshold {
                self.hold = hold;
                1.0
            } else if self.hold > 0.0 {
                self.hold -= 1.0;
                1.0
            } else {
                closed
            };
            let k = if target > self.open { attack } else { release };
            self.open += k * (target - self.open);
            *s *= self.open;
        }
    }

    /// Returns the strongest attenuation, dB (0 or less).
    fn compress(&mut self, samples: &mut [f32], c: Compressor) -> f32 {
        let attack = self.step(c.attack.max(0.0001));
        let release = self.step(c.release.max(0.005));
        let mut most = 0.0f32;
        for s in samples {
            let want = -c.change(to_db(s.abs()));
            // The wave goes through zero all the time, that is not a quiet sound.
            self.comp_held = want.max(self.comp_held * (1.0 - release));
            self.comp_db += (self.comp_held - self.comp_db) * attack;
            most = most.max(self.comp_db);
            *s *= from_db(c.makeup_db - self.comp_db);
        }
        -most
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

    /// The person has gone over to another of their measured voices (from talking to a whisper, for
    /// example): its volume. Without a measurement the gain only follows slowly, otherwise it
    /// would jump at every quiet word.
    fn another_voice(&mut self, db: f32, seconds: f32, range: VoiceRange) -> Option<f32> {
        range.normal_db?;
        let near = self.near_db.unwrap_or(db);
        let near = near + (db - near) * (seconds / NEAR).min(1.0);
        self.near_db = Some(near);
        let now = range.nearest(near, self.voice_db)?;
        let Some(current) = self.voice_db else {
            // The very first words: the gain starts from the usual voice.
            self.voice_db = range.normal_db;
            return None;
        };
        // One louder syllable of a whisper does not start the count anew.
        self.other_db = match self.other_db {
            (other, time) if now == current => (other, (time - seconds).max(0.0)),
            (Some(other), time) if other == now => (Some(other), time + seconds),
            _ => (Some(now), seconds),
        };
        if now == current {
            return None;
        }
        let enough = if now < current {
            QUIETER_AFTER
        } else {
            LOUDER_AFTER
        };
        if self.other_db.1 < enough {
            return None;
        }
        self.other_db = (None, 0.0);
        self.voice_db = Some(now);
        // Not the volume of this moment: a word has only begun.
        Some(now)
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
            // A shout, not an ordinary loud vowel: it does not wait for the average.
            if db + self.auto_db > AUTO_TARGET + LOUD {
                level = level.max(db - LOUD / 2.0);
            }
            if let Some(voice) = self.another_voice(db, seconds, range) {
                level = voice;
                self.jumping = true;
            }
            self.speech_db = Some(level);
            self.heard = self.heard.saturating_add(1);
            let want = (AUTO_TARGET - level).clamp(lowest, highest);
            self.jumping &= (want - self.auto_db).abs() > 1.0;
            // A new microphone (the first 4 s of speech) adjusts faster.
            let up = if self.jumping {
                JUMP
            } else if self.auto_db == 0.0 || self.heard < 400 {
                1.5
            } else if range.quiet_db.is_some() {
                // The whisper is known, noise will not be taken for it.
                0.6
            } else {
                0.25
            };
            let down = if self.jumping {
                JUMP
            } else if want < self.auto_db - 3.0 {
                3.0
            } else {
                1.0
            };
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
            // In a pause. What the compressor adds is taken back too.
            (self.auto_db - PAUSE_DROP).max(self.auto_db.min(0.0)) - self.makeup_db
        };
        let target = from_db(target);
        let k = self.step(if self.speaking > 0.0 { 0.03 } else { 0.4 });
        for s in samples {
            self.auto_now += k * (target - self.auto_now);
            *s *= self.auto_now;
        }
    }

    /// Returns the strongest attenuation, dB (0 or less).
    fn limit(&mut self, samples: &mut [f32], ceiling: f32, release: f32) -> f32 {
        let recover = self.step(release);
        let mut lowest = 1.0f32;
        for s in samples {
            *s = self.limiter.next(*s, ceiling, recover);
            lowest = lowest.min(self.limiter.gain);
        }
        to_db(lowest)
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
    use super::super::whole::Whole as Chain;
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

    const COMPRESSOR: Compressor = Compressor {
        threshold_db: -24.0,
        ratio: 4.0,
        attack: 0.005,
        release: 0.2,
        knee_db: 0.0,
        makeup_db: 3.0,
    };

    fn gate(threshold_db: f32) -> Gate {
        Gate {
            threshold_db,
            reduce_db: 80.0,
            hold: 0.25,
            release: 0.12,
        }
    }

    #[test]
    fn default_settings_leave_sound_alone() {
        let source = tone(0.5, 0.2, 440.0);
        let mut out = source.clone();
        Chain::new(RATE, 0.0).process(&mut out, 1.0, &MicSettings::default());
        assert!(source.iter().zip(&out).all(|(a, b)| (a - b).abs() < 1e-4));
    }

    /// The biggest step between neighbouring samples.
    fn roughness(s: &[f32]) -> f32 {
        s.windows(2).fold(0.0, |m, w| m.max((w[1] - w[0]).abs()))
    }

    #[test]
    fn changed_settings_neither_break_the_sound_nor_click() {
        let base = MicSettings {
            low_cut: Some(LowCut {
                hz: 80.0,
                slope: 12,
            }),
            limiter: Some(Limiter {
                ceiling_db: -3.0,
                release: 0.1,
            }),
            ..MicSettings::default()
        };
        let cut = |hz: f32, slope: u32| MicSettings {
            low_cut: Some(LowCut { hz, slope }),
            ..base
        };
        // A slider dragged there and back, a steeper cut, a module off and on again.
        let turns: Vec<MicSettings> = (0..40)
            .map(|i| cut(80.0 + (i % 20) as f32 * 4.0, 12))
            .chain([cut(80.0, 48), cut(80.0, 6)])
            .chain([MicSettings {
                limiter: None,
                ..base
            }])
            .chain([
                base,
                MicSettings {
                    gain_db: 3.0,
                    ..base
                },
                base,
            ])
            .collect();
        let mut sound = tone(0.3, turns.len() as f32 * 0.2, 440.0);
        let mut chain = Chain::new(RATE, 0.0);
        for (i, part) in sound.chunks_mut(480).enumerate() {
            chain.process(part, 1.0, &turns[(i / 20).min(turns.len() - 1)]);
        }
        let heard = &sound[4_800..];
        // The tone alone moves by 0.0173 per sample, 3 dB louder by 0.0244.
        assert!(roughness(heard) < 0.026, "{}", roughness(heard));
        for part in heard.chunks(480) {
            assert!(peak(part) > 0.25, "{}", peak(part));
        }
    }

    #[test]
    fn a_known_gain_does_not_restart_the_sound() {
        let settings = MicSettings {
            auto_gain: true,
            ..MicSettings::default()
        };
        let mut chain = Chain::new(RATE, 0.0);
        let mut sound = tone(0.1, 2.0, 440.0);
        let (first, second) = sound.split_at_mut(48_000);
        for part in first.chunks_mut(480) {
            chain.process(part, 1.0, &settings);
        }
        chain.set_auto_db(chain.auto_db());
        assert!(chain.fits(RATE));
        let start = second.len() / 2;
        for part in second.chunks_mut(480) {
            chain.process(part, 1.0, &settings);
        }
        assert!(peak(&second[..480]) > 0.8 * peak(&second[start..start + 480]));
    }

    #[test]
    fn gate_silences_quiet_and_opens_for_voice() {
        let settings = MicSettings {
            gate: Some(gate(-40.0)),
            ..MicSettings::default()
        };
        let mut chain = Chain::new(RATE, 0.0);
        let mut quiet = tone(0.003, 1.5, 440.0);
        chain.process(&mut quiet, 1.0, &settings);
        assert!(peak(&quiet[quiet.len() - 4_800..]) < 1e-4);
        let mut voice = tone(0.3, 0.2, 440.0);
        chain.process(&mut voice, 1.0, &settings);
        assert!(peak(&voice[4_800..]) > 0.28);
        // A short pause in speech does not close the threshold.
        let mut pause = tone(0.003, 0.2, 440.0);
        chain.process(&mut pause, 1.0, &settings);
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
            Chain::new(RATE, 0.0).process(&mut s, 1.0, &settings);
            peak(&s)
        };
        assert!((run(0.1, 6.0) - 0.1995).abs() < 0.002);
        assert!((run(0.1, -6.0) - 0.0501).abs() < 0.001);
        assert!(run(0.9, 18.0) <= CEILING + 1e-3);
    }

    #[test]
    fn webrtc_scale_gives_the_same_result() {
        let settings = MicSettings {
            gate: Some(gate(-50.0)),
            gain_db: 6.0,
            ..MicSettings::default()
        };
        let mut unit = tone(0.2, 0.1, 300.0);
        let mut scaled: Vec<f32> = unit.iter().map(|s| s * 32_768.0).collect();
        Chain::new(RATE, 0.0).process(&mut unit, 1.0, &settings);
        Chain::new(RATE, 0.0).process(&mut scaled, 32_768.0, &settings);
        assert!(
            unit.iter()
                .zip(&scaled)
                .all(|(a, b)| (a - b / 32_768.0).abs() < 1e-4)
        );
    }

    #[test]
    fn cut_noise_does_not_open_the_threshold() {
        let mut settings = MicSettings {
            gate: Some(gate(-40.0)),
            ..MicSettings::default()
        };
        let run = |settings: MicSettings| {
            let mut chain = Chain::new(RATE, 0.0);
            let mut hum = tone(0.05, 1.5, 200.0);
            chain.process(&mut hum, 1.0, &settings);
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
                chain.process(&mut s, 1.0, &settings);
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
            chain.process(part, 1.0, &settings);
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
                chain.process(&mut s, 1.0, &settings);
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
                range: voice,
                ..MicSettings::default()
            };
            let mut chain = Chain::new(RATE, 0.0);
            for i in 0..1_000 {
                let mut s = tone(if i % 50 < 40 { level } else { 0.0 }, 0.01, 400.0);
                chain.process(&mut s, 1.0, &settings);
            }
            chain.auto_db()
        };
        let known = |quiet: f32| VoiceRange {
            quiet_db: Some(quiet),
            ..VoiceRange::default()
        };
        // A whisper of -48 dB: without the measurement the gain stops at 18.
        assert!((run(0.0056, VoiceRange::default()) - 18.0).abs() < 0.1);
        assert!((run(0.0056, known(-48.0)) - gain_for(-48.0)).abs() < 1.0);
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
            Chain::new(RATE, 0.0).process(&mut s, 1.0, &settings);
            to_db(peak(&s[s.len() / 2..]))
        };
        let comp = MicSettings {
            compressor: Some(COMPRESSOR),
            ..MicSettings::default()
        };
        // 24 dB above the threshold become 6, and 3 dB of makeup.
        assert!((run(from_db(0.0), comp) + 15.0).abs() < 1.0);
        // Below the threshold only the makeup works.
        assert!((run(from_db(-40.0), comp) + 37.0).abs() < 0.2);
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
            chain.process(&mut tone(1.0, 0.1, 400.0), 1.0, &settings);
            let mut quiet = tone(0.05, 0.1, 400.0);
            chain.process(&mut quiet, 1.0, &settings);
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
            Chain::new(RATE, 0.0).process(&mut s, 1.0, &settings);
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
                range: VoiceRange {
                    quiet_db: Some(voice_db - 12.0),
                    normal_db: Some(voice_db),
                    loud_db: Some((voice_db + 12.0).min(-3.0)),
                },
                ..MicSettings::default()
            };
            let mut chain = Chain::new(RATE, gain_for(voice_db));
            let mut out = Vec::new();
            for i in 0..1_000 {
                let level = if i % 50 < 40 { from_db(peak_db) } else { 0.0 };
                let mut s = tone(level, 0.01, 400.0);
                chain.process(&mut s, 1.0, &settings);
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

    /// The volume of a voice in every step of `levels` (dB, half a second each) after two seconds of
    /// the usual one.
    fn steps(levels: &[f32], settings: MicSettings) -> Vec<f32> {
        let mut chain = Chain::new(RATE, gain_for(-35.0));
        let mut out = Vec::new();
        for (n, level) in [-35.0; 4].iter().chain(levels).enumerate() {
            for i in 0..50 {
                let on = i % 25 < 20;
                let mut s = tone(from_db(level + 3.0) * f32::from(on), 0.01, 400.0);
                chain.process(&mut s, 1.0, &settings);
                if i == 40 && n >= 4 {
                    out.push(to_db(peak(&s)));
                }
            }
        }
        out
    }

    #[test]
    fn a_measured_whisper_and_shout_come_out_at_the_usual_volume_at_once() {
        let settings = MicSettings {
            auto_gain: true,
            range: VoiceRange {
                quiet_db: Some(-48.0),
                normal_db: Some(-35.0),
                loud_db: Some(-20.0),
            },
            ..MicSettings::default()
        };
        let usual = steps(&[-35.0], settings)[0];
        for (level, near) in [(-48.0, 8.0), (-20.0, 5.0)] {
            // A moment to notice, then back. The whisper stays a little quieter on purpose.
            let heard = steps(&[level, level, -35.0, -35.0, -35.0], settings);
            assert!(
                (heard[1] - usual).abs() < near,
                "{level}: {heard:?}, {usual}"
            );
            assert!(
                (heard[4] - usual).abs() < 3.0,
                "{level}: {heard:?}, {usual}"
            );
        }
    }

    #[test]
    fn knee_makes_the_compressor_start_smoothly() {
        let hard = COMPRESSOR;
        let soft = Compressor {
            knee_db: 12.0,
            ..hard
        };
        assert_eq!((hard.change(-24.0), hard.change(-60.0)), (0.0, 0.0));
        assert!((hard.change(-4.0) + 15.0).abs() < 1e-3);
        assert!(soft.change(-24.0) < -1.0);
        assert_eq!(soft.change(-31.0), 0.0);
        // Far from the threshold both are the same.
        assert!((soft.change(-4.0) - hard.change(-4.0)).abs() < 1e-3);
    }

    #[test]
    fn attack_and_release_are_as_long_as_asked() {
        let settings = MicSettings {
            compressor: Some(Compressor {
                attack: 0.05,
                release: 0.4,
                makeup_db: 0.0,
                ..COMPRESSOR
            }),
            ..MicSettings::default()
        };
        let mut chain = Chain::new(RATE, 0.0);
        let full = -COMPRESSOR.change(0.0);
        chain.process(&mut tone(1.0, 0.05, 400.0), 1.0, &settings);
        // One time constant is 63 % of the way.
        assert!(
            (chain.after.line.comp_db / full - 0.63).abs() < 0.08,
            "{}",
            chain.after.line.comp_db
        );
        chain.process(&mut tone(1.0, 0.5, 400.0), 1.0, &settings);
        let mut silence = vec![0.0; 19_200];
        chain.process(&mut silence, 1.0, &settings);
        assert!(
            (chain.after.line.comp_db / full - 0.37).abs() < 0.08,
            "{}",
            chain.after.line.comp_db
        );
    }

    #[test]
    fn meters_show_what_every_module_does() {
        let mut chain = Chain::new(RATE, 0.0);
        let settings = MicSettings {
            gate: Some(gate(-40.0)),
            compressor: Some(COMPRESSOR),
            limiter: Some(Limiter {
                ceiling_db: -20.0,
                release: 0.08,
            }),
            ..MicSettings::default()
        };
        chain.process(&mut tone(1.0, 0.5, 400.0), 1.0, &settings);
        let mut s = tone(1.0, 0.01, 400.0);
        chain.process(&mut s, 1.0, &settings);
        let m = chain.meters();
        assert!(m.input.abs() < 0.1 && m.gate.abs() < 0.1, "{m:?}");
        assert!((m.compressor + 18.0).abs() < 1.0, "{m:?}");
        assert!((m.limiter + 5.0).abs() < 1.0, "{m:?}");
        assert!((m.output + 20.0).abs() < 0.2, "{m:?}");
        chain.process(&mut vec![0.0; 96_000], 1.0, &settings);
        assert!(chain.meters().gate < -60.0);
    }

    #[test]
    fn a_soft_gate_only_makes_pauses_quieter() {
        let settings = MicSettings {
            gate: Some(Gate {
                reduce_db: 12.0,
                ..gate(-40.0)
            }),
            ..MicSettings::default()
        };
        let mut s = tone(0.003, 2.0, 440.0);
        Chain::new(RATE, 0.0).process(&mut s, 1.0, &settings);
        assert!((to_db(peak(&s[91_200..]) / 0.003) + 12.0).abs() < 0.5);
    }

    #[test]
    fn a_loud_microphone_goes_down_within_a_second() {
        let settings = MicSettings {
            auto_gain: true,
            ..MicSettings::default()
        };
        let mut chain = Chain::new(RATE, 0.0);
        for i in 0..100 {
            let mut s = tone(if i % 50 < 40 { 0.9 } else { 0.0 }, 0.01, 400.0);
            chain.process(&mut s, 1.0, &settings);
        }
        assert!(
            chain.auto_db() < AUTO_TARGET + 3.0 + 3.0,
            "{}",
            chain.auto_db()
        );
    }

    #[test]
    fn delay_is_what_the_sound_really_waits() {
        for (clicks, limiter) in [(false, false), (true, false), (false, true), (true, true)] {
            let settings = MicSettings {
                clicks,
                limiter: limiter.then_some(Limiter {
                    ceiling_db: -1.0,
                    release: 0.08,
                }),
                ..MicSettings::default()
            };
            let mut s = vec![0.0; 9_600];
            s.extend(tone(0.5, 0.1, 400.0));
            Chain::new(RATE, 0.0).process(&mut s, 1.0, &settings);
            let begins = s.iter().position(|v| v.abs() > 0.05).unwrap_or(0) as f32;
            let waited = (begins - 9_600.0) / RATE as f32;
            let said = super::super::delay(&settings);
            assert!((waited - said).abs() < 0.002, "{waited} s, not {said}");
        }
    }
}
