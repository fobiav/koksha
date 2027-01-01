//! The voice of any microphone at one volume and without noise.
//!
//! microphone → cut tops → 48 kHz → low cut → "b" and "p" → rough gain → neural network →
//! highs of a 16 kHz microphone → proof that no voice is lost → knocks → even volume → words louder than the others → background
//! between words → light compression → limiter.
//!
//! How strong every stage is follows from what the microphone gives: a studio one is hardly
//! touched, a noisy one is cleaned at full strength. The rough gain comes before the network,
//! because a network taught on ordinary recordings takes a very quiet voice for noise. Nothing is
//! ever made louder until it is surely a voice.
//!
//! The network itself is outside: [`Voice::push`], then for every piece [`Voice::before`], the
//! network and [`Voice::after`], then [`Voice::pull`].

use std::collections::VecDeque;
use std::f32::consts::PI;

use crate::declip::Declip;
use crate::level::{Leveler, Peaks, Words};
use crate::limit::{LOOKAHEAD, Limiter};
use crate::listen::BINS;
use crate::listen::{HOP, Listener};
use crate::mic::Probe;
use crate::pitch::Pitch;
use crate::plosive::Plosive;
use crate::resample::Resampler;

const RATE: u32 = 48_000;
/// The rough gain brings the voice here, dB.
const ROUGH: f32 = -24.0;
/// The background may not get louder than this because of the gain, dB, even after cleaning.
const NOISE_MOST: f32 = -48.0;
/// After the gain the noise is brought here, dB: in headphones −64 is still heard as a hiss.
const UNHEARD: f32 = -82.0;
/// The least cleaning, dB: the cleaner the microphone, the more natural the voice may stay.
const CLEAN_LEAST: f32 = 14.0;
/// The voice is so much louder than the pauses only when the microphone cleans the sound itself, dB.
const SILENT: f32 = 45.0;
/// A piece louder than the target by this much is a shout, dB.
const SUDDEN: f32 = 11.0;
/// Nobody speaks: louder than the background by less than this, dB, and only in this part of the
/// frequencies.
const BARE: (f32, f32) = (8.0, 0.35);
/// The network rests after so many pieces without a voice: only when a person listens, not between the
/// words and the phrases.
const REST: u32 = 200;
/// It works again when something is louder than the background has been, dB, or sounds at more of the
/// frequencies.
const WAKE: (f32, f32) = (1.0, 0.07);
/// The answer of the network with no voice in it is this much quieter than the voice, dB.
const EMPTY: f32 = 38.0;
/// Between words the background is this much quieter than the voice, dB.
const BACKGROUND: f32 = 56.0;
/// This much quieter than the target volume is surely not a voice: it gets quieter still, by no
/// more than the second, dB.
const HUSH: (f32, f32) = (36.0, 14.0);
/// The network never gets a sound louder than this.
const NET_PEAK: f32 = 0.6;
/// The noise that stays under a voice is this much quieter than the voice, dB: it is not heard there.
const HIDDEN: f32 = 44.0;
/// And no more of the untouched sound than this, dB below it.
const ALIVE: f32 = 11.0;
/// Quieter than this in the microphone is not a voice, dB.
const VOICE_LEAST: f32 = -64.0;
/// A knock (a key, a mouse, a door) between words is made quieter by this much more, dB.
const KNOCK: f32 = 24.0;
/// Such a sound is this much quieter than the voice after the network, dB.
const KNOCK_BELOW: f32 = 14.0;
/// While the others sound, what is this much quieter than the voice, dB, is what the echo canceller has
/// left of them. It is made quieter by the second, dB, this many pieces after the last own word.
const ECHO: (f32, f32) = (16.0, 24.0);
const ECHO_AFTER: u32 = 25;
/// What is remembered about a microphone: the gain, the noise and the top frequency.
pub const MEMORY: usize = 1 + BINS + 1;
const CEILING: f32 = 0.891;

/// What a person can choose. The three levels are in [`Settings::none`], [`Settings::usual`] and
/// [`Settings::most`]; every switch can be turned off separately.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Settings {
    /// The volume of the voice for the others, dB.
    pub target_db: f32,
    /// The most the noise may be cleaned, dB.
    pub clean_db: f32,
    /// How even the volume is, 0…1: slowly, and by words.
    pub even: f32,
    /// How much of the untouched sound stays under a voice, so that it is alive, 0…1.
    pub room: f32,
    /// The quiet background between words is hushed to silence, 0…1.
    pub silence: f32,
    /// The network cleans the sound. If not, give [`Voice::after`] what [`Voice::before`] has given.
    pub noise: bool,
    /// Keys and the mouse are removed; otherwise they come back from the untouched sound.
    pub clicks: bool,
    /// The hum below a voice and the air of "b" and "p".
    pub lows: bool,
    /// The volume is found and held.
    pub gain: bool,
    /// The cut tops of the wave are drawn.
    pub declip: bool,
}

impl Settings {
    /// For a sound that is good already: only the limiter is left.
    pub fn none() -> Self {
        Self {
            target_db: -25.0,
            clean_db: 0.0,
            even: 0.0,
            room: 0.0,
            silence: 0.0,
            noise: false,
            clicks: false,
            lows: false,
            gain: false,
            declip: false,
        }
    }

    pub fn usual() -> Self {
        Self {
            target_db: -25.0,
            clean_db: 18.0,
            even: 0.3,
            room: 1.0,
            silence: 0.0,
            noise: true,
            clicks: true,
            lows: true,
            gain: true,
            declip: true,
        }
    }

    pub fn most() -> Self {
        Self {
            clean_db: 40.0,
            even: 1.0,
            silence: 1.0,
            ..Self::usual()
        }
    }
}

impl Default for Settings {
    fn default() -> Self {
        Self::usual()
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Report {
    /// Volumes in the microphone; `None`: not known yet.
    pub voice_db: Option<f32>,
    pub noise_db: Option<f32>,
    pub gain_db: f32,
    pub clean_db: f32,
    pub speaking: bool,
    /// Bursts of air of "b" and "p".
    pub plosives: u32,
    /// Pieces of a voice returned after the network.
    pub rescued: u32,
    /// The highest frequency the microphone really gives, Hz.
    pub top_hz: Option<f32>,
    /// The wave is cut off: the microphone has to be turned down in the system.
    pub overloaded: bool,
}

pub struct Voice {
    rate: u32,
    late_by: usize,
    settings: Settings,
    /// The others sound now, maybe from speakers near the microphone.
    others: bool,
    /// Pieces since the last own word.
    quiet: u32,
    declip: Declip,
    whole: Vec<f32>,
    to_net: Resampler,
    from_net: Resampler,
    input: Vec<f32>,
    ready: VecDeque<f32>,
    low_cut: LowCut,
    rough_db: f32,
    listener: Listener,
    probe: Probe,
    plosive: Plosive,
    pitch: Pitch,
    /// The part of the untouched voice returned where the network has lost it.
    rescue: f32,
    /// Pieces in which the network lost a voice.
    rescued: u32,

    knock: f32,
    /// A sound that the network has taken away goes on.
    lasting: bool,
    /// The volume lately, up at once and down slowly, and what it is multiplied by.
    held_db: f32,
    /// Pieces in a row where the network has found no voice.
    empty: u32,
    /// The loudest of them, dB, and the biggest part of the frequencies above the usual noise.
    background: (f32, f32),
    sleeps: bool,
    /// Pieces with nothing but the background, and how loud it is after the network.
    bare: u32,
    bare_db: f32,
    hush: f32,
    /// The untouched sound waits for the suppressor, with the rough gain it had.
    late: VecDeque<Late>,
    /// The volume of the last piece before the model of the noise, which is a piece late itself.
    speech: Speech,
    level: Leveler,
    /// The gain of the last sample.
    gain: f32,
    clean_db: f32,
    dry: f32,
    peaks: Peaks,
    words: Words,
    limiter: Limiter,
    overload: Overload,
}

impl Voice {
    /// `gain_db` is what was found for this microphone earlier, 0 if nothing. `late`: how many
    /// pieces later the network gives the sound.
    pub fn new(rate: u32, gain_db: f32, late: usize) -> Self {
        let rate = rate.max(8_000);
        let wait = rate as usize / 100 + 2;
        Self {
            rate,
            late_by: late,
            settings: Settings::default(),
            others: false,
            quiet: ECHO_AFTER,
            declip: Declip::new(rate),
            whole: Vec::new(),
            to_net: Resampler::new(rate, RATE),
            from_net: Resampler::new(RATE, rate),
            input: Vec::with_capacity(HOP * 2),
            ready: vec![0.0; wait].into(),
            low_cut: LowCut::new(80.0),
            rough_db: gain_db,
            listener: Listener::new(late),
            probe: Probe::default(),
            plosive: Plosive::default(),
            pitch: Pitch::default(),
            rescue: 0.0,
            rescued: 0,
            knock: 1.0,
            lasting: false,
            held_db: -120.0,
            empty: 0,
            background: (-120.0, 0.0),
            sleeps: false,
            bare: 0,
            bare_db: -60.0,
            hush: 1.0,
            late: vec![
                Late {
                    piece: [0.0; HOP],
                    rough: gain_db,
                    heard: -120.0,
                    share: 0.0
                };
                late
            ]
            .into(),
            speech: Speech::default(),
            level: Leveler::new(gain_db),
            gain: 1.0,
            clean_db: 24.0,
            dry: 0.03,
            peaks: Peaks::default(),
            words: Words::default(),
            limiter: Limiter::new(RATE as f32),
            overload: Overload::new(rate),
        }
    }

    pub fn set(&mut self, settings: Settings) {
        self.settings = settings;
    }

    /// Whether the others sound now or did a moment ago.
    pub fn others(&mut self, sound: bool) {
        self.others = sound;
    }

    /// How much later the sound comes out, seconds.
    pub fn delay(&self) -> f32 {
        let own = (self.rate as usize / 100 + 2) as f32
            + self.to_net.delay()
            + self.declip.delay() as f32;
        own / self.rate as f32
            + self.from_net.delay() / RATE as f32
            + self.late_by as f32 * 0.01
            + LOOKAHEAD
    }

    /// To start with next time: see [`Self::remember`]. The noise is as it is in the microphone.
    pub fn memory(&self) -> Vec<f32> {
        let by = from_db(-2.0 * self.rough_db);
        std::iter::once(self.level.slow_db(self.settings.target_db))
            .chain(self.listener.noise().iter().map(|n| n * by))
            .chain(std::iter::once(self.probe.top().unwrap_or(0.0)))
            .collect()
    }

    /// Right after `new`, with the gain that was given to it.
    pub fn remember(&mut self, memory: &[f32]) {
        let by = from_db(2.0 * self.rough_db);
        let noise: Vec<f32> = memory.iter().skip(1).take(BINS).map(|n| n * by).collect();
        self.listener.remember(&noise);
    }

    pub fn report(&self) -> Report {
        Report {
            voice_db: self.level.usual_db,
            noise_db: self.speech.noise_db,
            gain_db: self.level.now_db(),
            clean_db: self.clean_db,
            speaking: self.speech.now,
            plosives: self.plosive.count,
            rescued: self.rescued,
            top_hz: self.probe.top(),
            overloaded: self.overload.now(),
        }
    }

    /// Any number of samples from the microphone; full scale is 1. Gives how many pieces are ready
    /// for the network.
    pub fn push(&mut self, samples: &[f32]) -> usize {
        self.overload.push(samples);
        self.whole.clear();
        self.declip.on = self.settings.declip;
        self.whole
            .extend(samples.iter().map(|s| self.declip.next(*s)));
        self.to_net.push(&self.whole, &mut self.input);
        self.input.len() / HOP
    }

    /// The next piece for the network.
    pub fn before(&mut self) -> [f32; HOP] {
        let mut piece = [0.0; HOP];
        for (to, from) in piece.iter_mut().zip(self.input.drain(..HOP)) {
            *to = from;
        }
        self.prepare(&mut piece);
        piece
    }

    /// Nobody has spoken for a while: the network does not have to work on this piece, silence may be
    /// given to [`Self::after`] in place of its answer. See [`Rest`].
    pub fn rests(&self) -> bool {
        self.settings.noise && self.sleeps
    }

    /// What the network has given for it.
    pub fn after(&mut self, clean: &[f32; HOP]) {
        let piece = self.finish(clean);
        self.from_net.push(&piece, &mut self.ready);
    }

    /// As many samples as have been pushed.
    pub fn pull(&mut self, samples: &mut [f32]) {
        for s in samples {
            *s = self.ready.pop_front().unwrap_or(0.0);
        }
    }

    /// All of it at once, in place.
    pub fn process(&mut self, samples: &mut [f32], net: &mut dyn FnMut(&[f32; HOP]) -> [f32; HOP]) {
        for _ in 0..self.push(samples) {
            let piece = self.before();
            self.after(&net(&piece));
        }
        self.pull(samples);
    }

    fn prepare(&mut self, piece: &mut [f32; HOP]) {
        let s = self.settings;
        if s.lows {
            piece.iter_mut().for_each(|x| *x = self.low_cut.next(*x));
            self.plosive.process(piece);
        }

        // The rough gain moves slowly; what the suppressors know moves with it.
        let want = if s.noise {
            self.level.slow_db(ROUGH)
        } else {
            0.0
        };
        // Up quickly only while the volume of a new microphone is being found.
        let up = if self.level.settled() { 0.3 } else { 1.5 };
        let mut change = (want - self.rough_db).clamp(-1.0, up);
        // A sound too loud for the network turns the gain down at once, from its first sample.
        let peak = piece.iter().fold(0.0f32, |m, x| m.max(x.abs()));
        let over = 20.0
            * (peak * from_db(self.rough_db + change) / NET_PEAK)
                .max(1e-6)
                .log10();
        let sudden = over > 0.0 && s.noise;
        if sudden {
            change -= over;
        }
        self.rough_db += change;
        if change != 0.0 {
            self.listener.scale(from_db(change));
        }
        let to = from_db(self.rough_db);
        let from = if sudden {
            to
        } else {
            from_db(self.rough_db - change)
        };
        for (i, x) in piece.iter_mut().enumerate() {
            *x *= from + (to - from) * (i + 1) as f32 / HOP as f32;
        }

        self.listener.hear(piece);
        if self.listener.voice() {
            self.probe.hear(piece);
        }
        let heard = level_db(piece) - self.rough_db;
        let share = self.listener.share();
        // While the network finds no voice, the loudest that the background has been is known.
        let slept = self.sleeps;
        self.sleeps = self.empty > REST
            && heard < self.background.0 + WAKE.0
            && share < self.background.1 + WAKE.1;
        if slept && !self.sleeps {
            // A new sound: the network has to look at it, and at what comes after it.
            self.empty = REST / 2;
        }
        self.late.push_back(Late {
            piece: *piece,
            rough: self.rough_db,
            heard,
            share,
        });
    }

    fn finish(&mut self, clean: &[f32; HOP]) -> [f32; HOP] {
        let s = self.settings;
        let mut piece = [0.0; HOP];
        let Late {
            piece: source,
            rough,
            heard,
            share,
        } = self.late.pop_front().unwrap_or(Late {
            piece: [0.0; HOP],
            rough: self.rough_db,
            heard: -120.0,
            share: 0.0,
        });
        // Nothing but the background, now and in the next pieces.
        let floor = self.speech.noise_db.unwrap_or(-120.0) + BARE.0;
        let bare = share < BARE.1
            && heard < floor
            && self
                .late
                .iter()
                .take(3)
                .all(|l| l.share < BARE.1 && l.heard < floor);
        self.bare = if bare { self.bare + 1 } else { 0 };

        let kept = level_db(clean) - rough;
        let known = self.listener.voice();
        // The volume of the voice, once it is not a guess any more.
        let usual = self.level.usual_db.filter(|_| self.level.settled());
        let left = kept;
        // A network takes a very quiet voice for noise until the rough gain is found.
        let missed = usual.is_none()
            && known
            && kept < heard - 5.0
            && self.pitch.lasts > 0
            && self.speech.noise_db.is_none_or(|n| heard > n + 15.0);
        let kept = if missed { heard } else { kept };
        self.speech
            .hear(kept, heard, known, self.pitch.lasts, usual, self.others);
        // An own word is heard in the sound that waits too, before the network gives it.
        let own = |db: f32| usual.is_none_or(|u| db > u - ECHO.0);
        self.quiet = if own(kept) || self.late.iter().any(|l| own(l.heard)) {
            0
        } else {
            self.quiet.saturating_add(1)
        };
        let echo = self.others && s.gain && self.quiet > ECHO_AFTER;
        // Without the gain the voice stays as loud as it is.
        let aim = if s.gain {
            s.target_db
        } else {
            usual.unwrap_or(s.target_db)
        };
        let own_db = if s.gain { self.level.now_db() } else { 0.0 };
        // Until the voice is known, what the gain is made for.
        let voice = usual.unwrap_or(aim - own_db);
        // No voice: neither now nor a moment ago. An unknown one may be so quiet that the network has
        // taken it away.
        let unsure = usual.is_none() && known;
        if self.speech.now || unsure || left > voice - EMPTY || self.pitch.lasts > 2 {
            self.empty = 0;
            self.background = (-120.0, 0.0);
        } else {
            self.empty += 1;
            if !self.sleeps {
                self.background.0 = self.background.0.max(heard);
                self.background.1 = self.background.1.max(share);
            }
        }
        if self.speech.loud {
            let most = self
                .speech
                .noise_db
                .map_or(99.0, |n| NOISE_MOST + self.clean_db - n);
            self.level.speech(kept, aim, s.even, most);
        }
        let coming = self.late.iter().map(|l| l.heard);
        let word = self
            .words
            .next(kept, coming.clone(), Some(voice), self.speech.loud, s.even);
        // A shout: what is still too loud after that.
        let left_db = std::iter::once(kept).chain(coming).map(|db| db - word);
        self.level.ahead(left_db, aim + SUDDEN);
        // The remainder is for the even noise only. A key or a door is much louder than the noise and
        // the network has removed it: it must not come back with the remainder.
        let noise = self.speech.noise_db.unwrap_or(heard);
        let above_noise = heard - noise;
        let knock = if left > heard - 10.0 {
            0.0
        } else if self.pitch.lasts > 0 {
            (above_noise - 9.0).clamp(0.0, 40.0)
        } else if above_noise > 5.0 {
            // Down to the background, so that it is not heard in it.
            above_noise.min(40.0)
        } else {
            0.0
        };
        let most = s.clean_db.max(0.0);
        let need = noise + own_db - UNHEARD;
        self.clean_db += (need.clamp(CLEAN_LEAST.min(most), most) - self.clean_db) * 0.05;

        // The cords sound, it is as loud as the voice usually is, and the network has taken it away.
        self.pitch.hear(&source);
        let as_loud = usual.map_or(heard > noise + 25.0, |u| {
            heard > u - 16.0 && u > noise + 25.0
        });
        let lost = !echo && self.pitch.lasts >= 4 && as_loud && left < heard - 8.0;
        self.rescued += u32::from(lost);
        // A headset that cleans the sound itself is silent between words. What lasts there is a voice: the
        // network takes a long "s" after the silence for a noise.
        let silent = usual.is_some_and(|u| u - noise > SILENT);
        let as_voice = |h: f32| usual.is_some_and(|u| h > u - 24.0);
        let ahead = self.late.iter().take(3).all(|l| as_voice(l.heard));
        self.lasting = silent && left < heard - 8.0 && as_voice(heard) && (ahead || self.lasting);
        let rescue = if lost || self.lasting { 0.8 } else { 0.0 };
        // Between words what is left of the knock itself goes too; under a voice it is not touched.
        let below = usual.map_or(0.0, |u| u - KNOCK_BELOW - left);
        let hush = if s.clicks {
            from_db(-(knock * 2.0).min(below).clamp(0.0, KNOCK))
        } else {
            1.0
        };
        let (hush, dry_most) = if echo {
            (hush.min(from_db(-ECHO.1)), from_db(-ECHO.1))
        } else {
            (hush, 1.0)
        };

        let gain = from_db(if s.gain { self.level.now_db() } else { 0.0 } - word - rough);
        // A voice without the last trace of its room is dead, and what a network takes away changes from
        // moment to moment. Under a voice as much of the untouched sound stays as the voice hides.
        let above = usual.map_or(0.0, |u| u - noise);
        let alive = (HIDDEN - above).max(ALIVE).min(self.clean_db);
        let depth = if self.speech.now && knock == 0.0 && usual.is_some() {
            self.clean_db + (alive - self.clean_db) * s.room
        } else {
            self.clean_db
        };
        // Keys that the person wants to be heard come back as they were.
        let back = !s.clicks && knock > 0.0;
        let dry = if !s.noise {
            0.0
        } else if back {
            0.8
        } else {
            from_db(-depth.max(0.0) - knock)
        }
        .min(dry_most);
        let g0 = self.gain;
        for i in 0..HOP {
            let t = (i + 1) as f32 / HOP as f32;
            // Down in a millisecond, up slowly.
            self.dry += (dry - self.dry) * if dry < self.dry || back { 0.06 } else { 0.003 };
            self.knock += (hush - self.knock) * if hush < self.knock { 0.06 } else { 0.003 };
            self.rescue +=
                (rescue - self.rescue) * if rescue > self.rescue { 0.004 } else { 0.000_5 };
            let dry = self.dry.max(self.rescue);
            let x =
                (clean[i] * self.knock.max(self.rescue) + source[i] * dry) * (g0 + (gain - g0) * t);
            piece[i] = x;
        }
        self.gain = gain;
        if !s.gain && !s.noise {
            piece
                .iter_mut()
                .for_each(|x| *x = self.limiter.next(*x, CEILING));
            return piece;
        }
        self.held_db = level_db(&piece).max(self.held_db - 0.7);
        let hush = (aim - HUSH.0 - self.held_db).clamp(0.0, HUSH.1.min(most));
        // Some networks leave a quiet background as it is, and it is heard between the words.
        let hush = if self.bare > 2 && s.silence > 0.0 {
            self.bare_db += (level_db(&piece) - self.bare_db) * 0.2;
            hush.max((self.bare_db - aim + BACKGROUND).clamp(0.0, 26.0f32.min(most)) * s.silence)
        } else {
            hush
        };
        let hush = from_db(-hush);
        for x in &mut piece {
            self.hush += (hush - self.hush)
                * if hush > self.hush {
                    0.01
                } else if self.bare > 2 {
                    0.002
                } else {
                    0.000_5
                };
            *x = self.limiter.next(self.peaks.next(*x * self.hush), CEILING);
        }
        piece
    }
}

/// Runs a network only when it is needed. Almost all the load of the processing is the network, and in
/// a talk a person mostly listens.
///
/// A network that has just woken takes the first sounds for a noise. But its answer is about a piece that
/// was given `late` pieces ago, so when somebody starts to speak there is still time to give it what was
/// before that too, a few pieces at once, so that the load does not jump.
pub struct Rest {
    late: usize,
    /// The last pieces that were not given.
    kept: VecDeque<(u64, [f32; HOP])>,
    /// Numbers of the pieces that the network works on.
    given: VecDeque<u64>,
    answers: VecDeque<(u64, [f32; HOP])>,
    now: u64,
    /// How many times the network has worked, for measurements.
    pub worked: u64,
}

impl Rest {
    /// So many pieces before the start are given too.
    const BEFORE: usize = 10;
    /// No more than this at once.
    const AT_ONCE: usize = 4;

    pub fn new(late: usize) -> Self {
        Self {
            late,
            kept: VecDeque::new(),
            given: VecDeque::new(),
            answers: VecDeque::new(),
            now: 0,
            worked: 0,
        }
    }

    /// `rests`: [`Voice::rests`]. Gives what the network would give: the piece from `late` pieces ago.
    pub fn next(
        &mut self,
        piece: &[f32; HOP],
        rests: bool,
        net: &mut dyn FnMut(&[f32; HOP]) -> [f32; HOP],
    ) -> [f32; HOP] {
        self.kept.push_back((self.now, *piece));
        if rests {
            while self.kept.len() > Self::BEFORE {
                self.kept.pop_front();
            }
        } else {
            for _ in 0..Self::AT_ONCE {
                let Some((number, piece)) = self.kept.pop_front() else {
                    break;
                };
                let answer = net(&piece);
                self.worked += 1;
                self.given.push_back(number);
                if self.given.len() > self.late
                    && let Some(about) = self.given.pop_front()
                {
                    self.answers.push_back((about, answer));
                }
            }
        }
        let wanted = self.now.checked_sub(self.late as u64);
        self.now += 1;
        while let Some((about, answer)) = self.answers.front() {
            match Some(*about).cmp(&wanted) {
                std::cmp::Ordering::Less => _ = self.answers.pop_front(),
                std::cmp::Ordering::Equal => return *answer,
                std::cmp::Ordering::Greater => break,
            }
        }
        [0.0; HOP]
    }
}

/// A piece that waits for the network.
#[derive(Clone)]
struct Late {
    piece: [f32; HOP],
    rough: f32,
    heard: f32,
    /// How much of it is louder than the background, 0…1.
    share: f32,
}

/// Whether somebody speaks: by what is left after the suppressor, so noise is not taken for it.
struct Speech {
    /// Loud enough to measure the volume by.
    loud: bool,
    /// Speaks or has just finished.
    now: bool,
    in_a_row: u32,
    hold: u32,
    /// Pieces of a much quieter voice.
    far: u32,
    noise_db: Option<f32>,
    smooth: Option<f32>,
    lowest: f32,
    pieces: u32,
    /// Pieces since digital silence.
    opened: u32,
}

impl Default for Speech {
    fn default() -> Self {
        Self {
            loud: false,
            now: false,
            in_a_row: 0,
            hold: 0,
            far: 0,
            noise_db: None,
            smooth: None,
            lowest: f32::MAX,
            pieces: 0,
            opened: 0,
        }
    }
}

impl Speech {
    /// Pieces: speech lasts longer than a click; the end of a word is quiet.
    const IN_A_ROW: u32 = 4;
    const HOLD: u32 = 25;
    const FAR: u32 = 50;
    /// The noise is looked for in every one and a half seconds.
    const WINDOW: u32 = 150;

    /// Volumes of a piece in the microphone, dB: after the suppressor and before it.
    /// `known`: the suppressor says it is a voice.
    /// `others`: they sound now, so a quiet voice may be theirs.
    fn hear(
        &mut self,
        kept: f32,
        heard: f32,
        known: bool,
        cords: u32,
        usual: Option<f32>,
        others: bool,
    ) {
        // What is left in noise is quieter than the noise; a voice under it is still a voice.
        let left = self.noise_db.map_or(-80.0, |n| n - 8.0).max(-80.0);
        let above = |by: f32| usual.is_none_or(|u| kept > u - by);
        // The network leaves most of a voice and little of the noise.
        let sure = match self.noise_db {
            Some(n) => kept > n + 15.0 || kept > n + 4.0 && kept > heard - 5.0,
            // Nothing has been quiet yet: only a plainly loud voice.
            None => cords >= 3 || kept > -40.0 && kept > heard - 5.0,
        };
        let voice = kept > left.max(VOICE_LEAST)
            && if usual.is_some() {
                known && above(40.0) && (sure || above(20.0)) || above(14.0)
            } else {
                known && sure
            };
        self.in_a_row = if voice { self.in_a_row + 1 } else { 0 };
        if self.in_a_row >= Self::IN_A_ROW {
            self.hold = Self::HOLD;
        } else {
            self.hold = self.hold.saturating_sub(1);
        }
        self.now = self.hold > 0;
        let speech = self.in_a_row >= Self::IN_A_ROW;
        // Much quieter than usual: somebody else in the room, or the person has moved away. It is
        // the second one if the usual voice is not heard any more.
        if speech && above(16.0) {
            self.far = 0;
        } else if speech && !others {
            self.far += 1;
        }
        self.loud = speech && (above(16.0) || self.far > Self::FAR);
        self.background(heard, cords > 0);
    }

    /// The noise is what the volume falls to between words, even in the shortest pauses.
    fn background(&mut self, heard: f32, cords: bool) {
        // The device has just opened or has been muted: its silence is not the noise of the room.
        if heard < -110.0 {
            self.opened = 0;
            return;
        }
        self.opened += 1;
        if self.opened < 15 {
            return;
        }
        let smooth = self.smooth.map_or(heard, |s| s + (heard - s) * 0.25);
        self.smooth = Some(smooth);
        self.lowest = self.lowest.min(smooth);
        self.pieces += 1;
        // A phrase from the very first moment is not noise.
        let first = self.noise_db.is_none() && self.pieces >= 30 && !cords && self.lowest < -45.0;
        if self.noise_db.is_some_and(|n| self.lowest + 1.5 < n) {
            // Slowly: one strange piece, such as the edge of a mute, says nothing.
            self.noise_db = self.noise_db.map(|n| (n - 0.5).max(self.lowest + 1.5));
        }
        if first || self.pieces == Self::WINDOW {
            // The lowest moment is a little quieter than the noise usually is.
            let now = self.lowest + 1.5;
            let known = self.noise_db.unwrap_or(now);
            self.noise_db = Some(if now < known {
                now
            } else {
                known + (now - known) * 0.5
            });
        }
        if self.pieces == Self::WINDOW {
            self.pieces = 0;
            self.lowest = f32::MAX;
        }
    }
}

/// Notices a wave that is cut off, at any volume: a cut wave spends much time at its very top, a
/// voice almost none.
struct Overload {
    second: Vec<f32>,
    size: usize,
    /// Up at once, down slowly.
    bad: f32,
}

impl Overload {
    fn new(rate: u32) -> Self {
        let size = rate as usize;
        Self {
            second: Vec::with_capacity(size),
            size,
            bad: 0.0,
        }
    }

    fn now(&self) -> bool {
        self.bad >= 1.0
    }

    fn push(&mut self, samples: &[f32]) {
        for s in samples {
            self.second.push(s.abs());
            if self.second.len() == self.size {
                let cut = Self::cut(&self.second);
                self.second.clear();
                self.bad = if cut {
                    (self.bad + 0.6).min(3.0)
                } else {
                    (self.bad - 0.2).max(0.0)
                };
            }
        }
    }

    fn cut(second: &[f32]) -> bool {
        let top = second.iter().fold(0.0f32, |m, s| m.max(*s));
        if top < 0.1 {
            return false;
        }
        let above = |part: f32| second.iter().filter(|s| **s > top * part).count() as f32;
        let at_top = above(0.98);
        at_top > second.len() as f32 * 0.001 && at_top / above(0.8) > 0.4
    }
}

/// 12 dB per octave.
struct LowCut {
    shape: [f32; 5],
    past: [f32; 2],
}

impl LowCut {
    fn new(hz: f32) -> Self {
        let w = 2.0 * PI * hz / RATE as f32;
        let alpha = w.sin() / std::f32::consts::SQRT_2;
        let a0 = 1.0 + alpha;
        let b = (1.0 + w.cos()) / 2.0 / a0;
        Self {
            shape: [b, -2.0 * b, b, -2.0 * w.cos() / a0, (1.0 - alpha) / a0],
            past: [0.0; 2],
        }
    }

    fn next(&mut self, x: f32) -> f32 {
        let [b0, b1, b2, a1, a2] = self.shape;
        let y = b0 * x + self.past[0];
        self.past = [b1 * x - a1 * y + self.past[1], b2 * x - a2 * y];
        y
    }
}

pub fn from_db(db: f32) -> f32 {
    10f32.powf(db / 20.0)
}

/// Average volume, dB.
pub fn level_db(samples: &[f32]) -> f32 {
    let power = samples.iter().map(|s| s * s).sum::<f32>() / samples.len().max(1) as f32;
    10.0 * (power + 1e-12).log10()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn noise(len: usize, level: f32) -> Vec<f32> {
        let mut seed = 1u32;
        (0..len)
            .map(|_| {
                seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
                ((seed >> 8) as f32 / (1 << 24) as f32 * 2.0 - 1.0) * level
            })
            .collect()
    }

    #[test]
    fn chunks_of_any_size_give_the_same_sound() {
        for rate in [48_000, 44_100, 16_000] {
            let source = noise(rate as usize, 0.1);
            let run = |sizes: &[usize]| {
                let mut v = Voice::new(rate, 0.0, 0);
                let mut out = source.clone();
                let (mut rest, mut i) = (&mut out[..], 0);
                while !rest.is_empty() {
                    let n = sizes[i % sizes.len()].min(rest.len());
                    let (now, next) = rest.split_at_mut(n);
                    v.process(now, &mut |p| *p);
                    rest = next;
                    i += 1;
                }
                out
            };
            assert!(run(&[rate as usize / 100]) == run(&[128]));
            assert!(run(&[rate as usize / 100]) == run(&[1, 7, 333, 50]));
        }
    }

    #[test]
    fn nothing_is_louder_than_the_ceiling_and_silence_stays_silence() {
        let mut v = Voice::new(48_000, 40.0, 0);
        let mut loud = noise(96_000, 1.0);
        loud.chunks_mut(480).for_each(|p| v.process(p, &mut |p| *p));
        let bad = loud.iter().position(|s| s.is_nan() || s.abs() > CEILING);
        assert_eq!(bad.map(|i| (i, loud[i])), None);
        let mut v = Voice::new(48_000, 0.0, 0);
        let mut silent = vec![0.0; 96_000];
        silent
            .chunks_mut(480)
            .for_each(|p| v.process(p, &mut |p| *p));
        assert!(silent.iter().all(|s| s.abs() < 1e-6));
        assert_eq!(v.report().voice_db, None);
    }

    #[test]
    fn the_gain_does_not_move_without_a_voice() {
        let mut v = Voice::new(48_000, 12.0, 0);
        noise(480_000, 0.01)
            .chunks_mut(480)
            .for_each(|p| v.process(p, &mut |p| *p));
        assert_eq!(v.report().gain_db, 12.0);
    }

    /// What the echo canceller has left of the others is neither raised nor taken for the own voice.
    #[test]
    fn the_others_from_the_speakers_are_not_raised() {
        // Syllables of a voice, `level` is the loudest.
        let talk = |seconds: usize, level: f32| -> Vec<f32> {
            (0..seconds * 48_000)
                .map(|i| {
                    let t = i as f32 / 48_000.0;
                    let tone: f32 = (1..12)
                        .map(|h| (2.0 * PI * 140.0 * h as f32 * t).sin() / h as f32)
                        .sum();
                    tone * (t * 2.0 * PI * 2.0).sin().max(0.0) * level
                })
                .collect()
        };
        let run = |others: bool| {
            let mut v = Voice::new(48_000, 0.0, 0);
            let say = |v: &mut Voice, sound: Vec<f32>| {
                let mut sound = sound;
                sound
                    .chunks_mut(480)
                    .for_each(|p| v.process(p, &mut |p| *p));
                level_db(&sound[sound.len() / 2..])
            };
            let own = say(&mut v, talk(12, 0.1));
            let gain = v.report().gain_db;
            v.others(others);
            let echo = say(&mut v, talk(30, 0.1 * from_db(-22.0)));
            let after = v.report().gain_db;
            let again = say(&mut v, talk(4, 0.1));
            (own, echo, after - gain, again)
        };
        let (own, echo, raised, again) = run(true);
        assert!(raised.abs() < 0.5, "{raised}");
        assert!(echo < own - 40.0, "{own} {echo}");
        assert!(
            (again - own).abs() < 2.0,
            "the own voice stays: {own} {again}"
        );
        // Without the others it is the person who has moved away.
        let (_, _, raised, _) = run(false);
        assert!(raised > 6.0, "{raised}");
    }

    #[test]
    fn a_cut_wave_is_noticed_and_a_whole_one_is_not() {
        let tone = |over: f32, scale: f32| {
            let mut o = Overload::new(48_000);
            let sound: Vec<f32> = (0..144_000)
                .map(|i| (over * (i as f32 * 0.02f32).sin()).clamp(-1.0, 1.0) * scale)
                .collect();
            o.push(&sound);
            o.now()
        };
        assert!(tone(2.0, 1.0) && tone(2.0, 0.4));
        assert!(!tone(1.0, 1.0) && !tone(1.0, 0.4));
    }

    #[test]
    fn a_resting_network_does_not_lose_the_start() {
        // A network that is five pieces late and changes nothing.
        let make = || {
            let mut line: VecDeque<[f32; HOP]> = vec![[0.0; HOP]; 5].into();
            move |p: &[f32; HOP]| {
                line.push_back(*p);
                line.pop_front().unwrap_or([0.0; HOP])
            }
        };
        let piece = |i: usize| [i as f32; HOP];
        let speaks = |i: usize| i < 100 || (200..260).contains(&i);
        // As `Voice::rests`, but sooner.
        let rests = |i: usize| (i.saturating_sub(50)..=i).all(|k| !speaks(k));
        let (mut net, mut rest) = (make(), Rest::new(5));
        for i in 0..300 {
            let out = rest.next(&piece(i), rests(i), &mut net);
            // The two pieces before the start are not lost either.
            if i >= 5 && (speaks(i - 5) || (198..200).contains(&(i - 5))) {
                assert_eq!(out[0], (i - 5) as f32, "piece {i}");
            }
        }
        assert_eq!(rest.worked, 150 + 110);
    }
}
