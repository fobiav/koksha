//! The volume. A quiet microphone becomes as loud as any other, but the voice stays alive: a word
//! said quietly is quiet, and a person who steps away sounds further away, only less than in life.
//!
//! Two volumes are followed. The usual one, over half a minute of speech, is brought to the target
//! fully: this is the microphone and the person. What the last seconds differ from it by is brought
//! partly (`even`): this is the distance. Single words are never touched. Only speech moves
//! anything: in pauses the gain stands still.

pub const RANGE: (f32, f32) = (-36.0, 45.0);
/// Pieces (10 ms) of speech in the averages.
const USUAL: f32 = 2_500.0;
const LATELY: f32 = 150.0;
/// Another person or another setting of the microphone: the last seconds differ from the usual by
/// more than this, dB, for this many pieces of speech.
const OTHER: f32 = 16.0;
const OTHER_AFTER: u32 = 300;
/// The volume of a new voice is known after this many pieces of speech.
const SETTLED: u32 = 100;
/// Speed of the gain, dB per piece: nobody hears it move.
const UP: f32 = 0.05;
const DOWN: f32 = 0.1;

/// A voice nobody has heard yet is taken for this loud, dB, as if it had been heard for so many
/// pieces: the gain comes to its place smoothly and does not jump after the first sounds.
const GUESS: f32 = -32.0;
const GUESS_FOR: f32 = 12.0;
/// The gain for a voice nobody has heard yet, dB.
const START: f32 = 7.0;
/// A shout is not the usual volume: it counts as louder than the usual by no more than this, dB.
const SHOUT: f32 = 7.0;
/// What is louder than allowed is made quieter by this part of the excess.
const SOFTER: f32 = 0.75;
/// The gain comes back after something loud, dB per piece, after so many pieces.
const BACK: f32 = 0.15;
const BACK_AFTER: u32 = 15;

/// An average of decibels: every moment counts the same, so one shout changes little.
#[derive(Debug, Clone, Copy, Default)]
struct Average {
    db: f32,
    count: f32,
}

impl Average {
    fn add(&mut self, db: f32, size: f32) {
        self.count = (self.count + 1.0).min(size);
        self.db += (db - self.db) / self.count;
    }
}

/// Loud moments make the volume people hear: it is above the average of decibels by this much.
const HEARD: f32 = 3.0;

#[derive(Debug, Clone, Default)]
pub struct Leveler {
    pub usual_db: Option<f32>,
    usual: Average,
    lately: Average,
    heard: u32,
    other: u32,
    pub gain_db: f32,
    /// How much the gain is lower now because something is suddenly loud, dB.
    held_db: f32,
    since: u32,
    known: bool,
}

impl Leveler {
    /// `gain_db`: known from the last time, 0 if nothing is known.
    pub fn new(gain_db: f32) -> Self {
        Self {
            gain_db: if gain_db == 0.0 {
                START
            } else {
                gain_db.clamp(RANGE.0, RANGE.1)
            },
            known: gain_db != 0.0,
            ..Self::default()
        }
    }

    /// The gain for the usual volume alone.
    pub fn slow_db(&self, target: f32) -> f32 {
        self.usual_db
            .map_or(self.gain_db, |u| (target - u).clamp(RANGE.0, RANGE.1))
    }

    /// The volume of this voice is already known well.
    pub fn settled(&self) -> bool {
        self.known && self.heard > 0 || self.heard >= SETTLED
    }

    /// The gain to use now.
    pub fn now_db(&self) -> f32 {
        (self.gain_db - self.held_db).max(RANGE.0)
    }

    /// The volumes of this piece and of those that come after it, dB before the gain. What will be
    /// louder than `most` is turned down in advance, so the start of a shout does not jump.
    pub fn ahead(&mut self, coming: impl Iterator<Item = f32>, most: f32) {
        let mut step: f32 = 0.0;
        let mut need: f32 = 0.0;
        for (i, db) in coming.enumerate() {
            let over = (db + self.gain_db - most).max(0.0) * SOFTER;
            step = step.max((over - self.held_db) / (i + 1) as f32);
            need = need.max(over);
        }
        if step > 0.0 {
            self.held_db += step;
            self.since = 0;
        } else {
            self.since += 1;
            if self.since > BACK_AFTER {
                self.held_db = (self.held_db - BACK).max(need);
            }
        }
    }

    /// `db`: volume of a piece of speech before the gain. `most`: the gain at which the noise would
    /// be heard.
    pub fn speech(&mut self, db: f32, target: f32, even: f32, most: f32) {
        if self.heard == 0 {
            let guess = if self.known {
                target - self.gain_db
            } else {
                GUESS
            };
            let count = if self.known { 300.0 } else { GUESS_FOR };
            self.usual = Average {
                db: guess - HEARD,
                count,
            };
            self.lately = self.usual;
            self.lately.count = GUESS_FOR;
        }
        self.heard = self.heard.saturating_add(1);
        let usual = self.usual.db;
        let away = self.lately.db - usual;
        self.other = if away.abs() > OTHER {
            self.other + 1
        } else {
            0
        };
        self.lately.add(db, LATELY);
        let size = if self.other > OTHER_AFTER {
            200.0
        } else {
            USUAL
        };
        // While the voice is new, everything is believed.
        let counts = if self.settled() && self.other <= OTHER_AFTER {
            db.min(usual + SHOUT)
        } else {
            db
        };
        self.usual.add(counts, size);
        let usual = self.usual.db + HEARD;
        self.usual_db = Some(usual);
        let want = target - usual - even * (self.lately.db - self.usual.db);
        let want = want.clamp(RANGE.0, RANGE.1.min(most.max(0.0)));
        let (up, down) = if self.settled() {
            (UP, DOWN)
        } else {
            (0.25, 0.6)
        };
        self.gain_db += (want - self.gain_db).clamp(-down, up);
    }
}

/// Words that are said louder than the others. The slow gain does not see them and the limiter sees only
/// the tops of the wave, so the whole word is turned down a little, before it starts and without a jump.
/// Quiet words are never raised: the distance to the microphone stays heard.
pub struct Words {
    /// How much louder than the average of the voice a stressed syllable usually is, dB.
    stress: f32,
    past: [f32; 2],
    down_db: f32,
    since: u32,
}

impl Default for Words {
    fn default() -> Self {
        Self {
            stress: Self::SYLLABLE,
            past: [0.0; 2],
            down_db: 0.0,
            since: 0,
        }
    }
}

impl Words {
    /// This many decibels above the usual syllable are left alone.
    const LEAVE: f32 = 1.0;
    /// A syllable is this much louder than the average of the voice, until it is measured.
    const SYLLABLE: f32 = 6.0;
    /// This part of the syllables is quieter than the usual stressed one.
    const PLACE: f32 = 0.8;
    const STEP: f32 = 0.02;
    /// Back after a word: pieces, then dB per piece.
    const HOLD: u32 = 10;
    const BACK: f32 = 0.2;

    /// How much quieter this piece has to be, dB. `now` and `coming`: volumes of this piece and of the
    /// next ones; `voice`: the usual volume of the voice, if it is known; `loud`: this is speech;
    /// `even`: 0…1.
    pub fn next(
        &mut self,
        now: f32,
        coming: impl Iterator<Item = f32>,
        voice: Option<f32>,
        loud: bool,
        even: f32,
    ) -> f32 {
        let power = |db: f32| 10f32.powf(db / 10.0);
        let mut all: Vec<f32> = self.past.to_vec();
        all.push(power(now));
        all.extend(coming.map(power));
        self.past = [self.past[1], power(now)];
        // 50 ms around every moment.
        let syllables: Vec<f32> = all
            .windows(5)
            .map(|w| 10.0 * (w.iter().sum::<f32>() / 5.0 + 1e-12).log10())
            .collect();
        let (Some(voice), Some(first)) = (voice, syllables.first()) else {
            return self.down_db;
        };
        if loud {
            // The place where this part of the syllables is below.
            self.stress += Self::STEP
                * if *first > voice + self.stress {
                    Self::PLACE
                } else {
                    Self::PLACE - 1.0
                };
            self.stress = self.stress.clamp(3.0, 9.0);
        }
        let from = voice + self.stress + Self::LEAVE;
        let part = 1.0 - (1.0 - even.clamp(0.0, 1.0)).powi(6);
        let mut step: f32 = 0.0;
        let mut need: f32 = 0.0;
        for (i, db) in syllables.iter().enumerate() {
            let want = (db - from).max(0.0) * part;
            step = step.max((want - self.down_db) / (i + 1) as f32);
            need = need.max(want);
        }
        if step > 0.0 {
            self.down_db += step;
            self.since = 0;
        } else {
            self.since += 1;
            if self.since > Self::HOLD {
                self.down_db = (self.down_db - Self::BACK).max(need);
            }
        }
        self.down_db
    }
}

/// Peaks: louder than `knee` becomes softer, two to one, before the limiter has to work.
#[derive(Default)]
pub struct Peaks {
    held: f32,
}

impl Peaks {
    pub fn next(&mut self, s: f32) -> f32 {
        const KNEE: f32 = 0.4;
        // 5 ms up, 120 ms down.
        let level = s.abs();
        let k = if level > self.held { 0.0042 } else { 0.000_17 };
        self.held += (level - self.held) * k;
        if self.held <= KNEE {
            s
        } else {
            s * (self.held / KNEE).powf(-0.5)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_loud_word_is_turned_down_before_it_starts() {
        let mut words = Words::default();
        // Usual syllables, then one 8 dB louder.
        let sound: Vec<f32> = (0..900)
            .map(|i| match i {
                800..=830 => -22.0,
                _ if i % 40 < 20 => -30.0,
                _ => -60.0,
            })
            .collect();
        let down: Vec<f32> = (0..890)
            .map(|i| {
                let coming = sound[i + 1..i + 6].iter().copied();
                words.next(sound[i], coming, Some(-36.0), sound[i] > -50.0, 0.2)
            })
            .collect();
        assert!(down[600..790].iter().all(|d| *d < 0.7));
        assert!(down[800] > 3.0, "{}", down[800]);
        assert!(down[815] > 3.5 && down[815] < 6.0);
        assert!(down.windows(2).all(|d| (d[1] - d[0]).abs() < 2.5));
    }
}
