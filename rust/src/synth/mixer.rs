use std::collections::VecDeque;

use super::{
    Order, Sound,
    piece::{Cut, Kind, Noise, Piece, Voice},
};

/// Sounds at a time; more of them only make noise.
const MOST: usize = 24;

struct Playing {
    voices: Vec<Voice>,
    volume: f32,
    lowpass: Option<Cut>,
    hall: Option<f32>,
}

/// Everything that sounds now, in one stream.
pub struct Mixer {
    rate: f32,
    playing: Vec<Playing>,
    noise: Noise,
    hall: Hall,
    fire: Fire,
    /// How much the loud is turned down now, dB.
    squeeze: f32,
    /// The sound waits here a little, so that a blow is turned down before it is heard.
    ahead: VecDeque<[f32; 2]>,
}

/// How long it waits, seconds.
const AHEAD: f32 = 0.005;

/// Even up to a half, then ever harder to make louder, never over one.
fn soft(s: f32) -> f32 {
    let over = s.abs() - 0.5;
    if over <= 0.0 {
        s
    } else {
        (0.5 + 0.5 * (over * 2.0).tanh()).copysign(s)
    }
}

struct Fire {
    level: f32,
    volume: f32,
    now: f32,
    soft: f32,
    cut: Cut,
}

impl Mixer {
    pub fn new(rate: u32) -> Self {
        let rate = rate as f32;
        let mut cut = Cut::default();
        cut.above(330.0, rate);
        Self {
            rate,
            playing: Vec::new(),
            noise: Noise::new(0x2545_f491),
            hall: Hall::new(rate),
            fire: Fire {
                level: 0.0,
                volume: 0.0,
                now: 0.0,
                soft: 0.0,
                cut,
            },
            squeeze: 0.0,
            ahead: vec![[0.0; 2]; (rate * AHEAD) as usize].into(),
        }
    }

    pub fn take(&mut self, order: Order) {
        match order {
            Order::Play(sound) => self.play(sound),
            Order::Fire(level, volume) => {
                self.fire.level = level.clamp(0.0, 1.0);
                self.fire.volume = volume.clamp(0.0, 1.0);
            }
        }
    }

    fn play(&mut self, sound: Sound) {
        if self.playing.len() >= MOST {
            self.playing.remove(0);
        }
        self.playing.push(Playing {
            voices: sound.pieces.into_iter().take(64).map(Voice::new).collect(),
            volume: sound.volume.clamp(0.0, 1.0),
            lowpass: sound.lowpass.map(|hz| {
                let mut cut = Cut::default();
                cut.above(hz.clamp(100.0, 18_000.0), self.rate);
                cut
            }),
            hall: sound.hall,
        });
    }

    pub fn silent(&self) -> bool {
        self.playing.is_empty()
            && self.fire.level * self.fire.volume <= 0.0
            && self.fire.now < 0.001
            && self.hall.silent()
    }

    /// Interleaved stereo.
    pub fn fill(&mut self, out: &mut [f32]) {
        // Something cracks in the fire about three times a second.
        let f = &self.fire;
        let chance = out.len() as f32 / 2.0 / self.rate * 3.0;
        if f.level > 0.4 && f.volume > 0.0 && self.noise.next().abs() < chance {
            self.play(Sound {
                pieces: vec![Piece {
                    kind: Kind::Air,
                    from: 1500.0,
                    to: 500.0,
                    gain: 0.16,
                    len: 0.03,
                    at: 0.0,
                    attack: 0.004,
                    top: 0.0,
                }],
                volume: self.fire.volume,
                ..Sound::default()
            });
        }
        for frame in out.as_chunks_mut::<2>().0 {
            let mut dry = 0.0;
            let mut wet = 0.0;
            for p in &mut self.playing {
                let mut sum = 0.0;
                for v in &mut p.voices {
                    sum += v.next(self.rate, &mut self.noise);
                }
                if let Some(cut) = &mut p.lowpass {
                    sum = cut.pass(sum);
                }
                if let Some(hall) = p.hall {
                    sum = (sum.clamp(-1.0, 1.0) * 2.4).tanh() * 0.95;
                    wet += sum * (0.5 + 0.5 * hall) * p.volume;
                }
                dry += sum * p.volume;
            }
            dry += self.fire.next(self.rate, &mut self.noise);
            let far = self.hall.next(wet);
            let gain = self.gain(dry.abs().max((dry + far[0]).abs()));
            self.ahead.push_back(far.map(|far| dry + far));
            let now = self.ahead.pop_front().unwrap_or_default();
            // Nothing is cut off with a crack, however loud the sum is.
            *frame = now.map(|s| soft(s * gain));
        }
        let rate = self.rate;
        self.playing
            .retain(|p| !p.voices.iter().all(|v| v.done(rate)));
        if self.silent() {
            self.squeeze = 0.0;
        }
    }

    /// The quiet is made louder and the loud is not: a run of blows stays even, and next to it a big
    /// one is really big.
    fn gain(&mut self, level: f32) -> f32 {
        const FROM: f32 = -24.0;
        const KNEE: f32 = 14.0;
        const LIFT: f32 = 6.0;
        let over = (20.0 * level.max(1e-5).log10() - FROM).max(0.0);
        let want = if over < KNEE {
            over * over / (2.0 * KNEE)
        } else {
            over - KNEE / 2.0
        };
        let time = if want > self.squeeze { 0.0015 } else { 0.25 };
        self.squeeze += (want - self.squeeze) / (time * self.rate);
        10f32.powf((LIFT - self.squeeze) / 20.0)
    }
}

impl Fire {
    fn next(&mut self, rate: f32, noise: &mut Noise) -> f32 {
        let want = self.level * self.volume * 0.28;
        if want <= 0.0 && self.now < 0.0005 {
            self.now = 0.0;
            return 0.0;
        }
        self.now += (want - self.now) / (0.15 * rate);
        self.soft = self.soft * 0.86 + noise.next() * 0.14;
        self.cut.pass(self.soft * 3.2) * self.now
    }
}

/// The echo of a big hall: eight sounds run round in it and mix with each other.
struct Hall {
    lines: [Vec<f32>; 8],
    at: [usize; 8],
    keep: [f32; 8],
    dull: [f32; 8],
    soft: f32,
    /// Samples until it is quiet.
    left: u32,
    lasts: u32,
}

impl Hall {
    const SECONDS: f32 = 2.8;

    fn new(rate: f32) -> Self {
        // Lengths without a common measure, 23–61 ms.
        const MS: [f32; 8] = [23.3, 28.7, 33.1, 38.9, 43.7, 49.3, 55.1, 61.3];
        Self {
            lines: MS.map(|ms| vec![0.0; (ms * rate / 1000.0) as usize]),
            at: [0; 8],
            keep: MS.map(|ms| 10f32.powf(-3.0 * ms / 1000.0 / Self::SECONDS)),
            dull: [0.0; 8],
            soft: 0.0,
            left: 0,
            lasts: (rate * Self::SECONDS * 1.2) as u32,
        }
    }

    fn silent(&self) -> bool {
        self.left == 0
    }

    fn next(&mut self, x: f32) -> [f32; 2] {
        if x != 0.0 {
            self.left = self.lasts;
        } else if self.left == 0 {
            return [0.0; 2];
        } else {
            self.left -= 1;
            if self.left == 0 {
                self.lines.iter_mut().for_each(|l| l.fill(0.0));
                self.dull = [0.0; 8];
            }
        }
        self.soft = self.soft * 0.8 + x * 0.2;
        let mut out = [0.0f32; 8];
        for (i, o) in out.iter_mut().enumerate() {
            self.dull[i] += (self.lines[i][self.at[i]] - self.dull[i]) * 0.85;
            *o = self.dull[i] * self.keep[i];
        }
        let all = out.iter().sum::<f32>() / 4.0;
        for i in 0..8 {
            let line = &mut self.lines[i];
            line[self.at[i]] = self.soft * 0.35 + out[i] - all;
            self.at[i] = (self.at[i] + 1) % line.len();
        }
        [
            out[0] - out[2] + out[4] - out[6],
            out[1] - out[3] + out[5] - out[7],
        ]
        .map(|s| s * Self::LOUD)
    }

    const LOUD: f32 = 0.9;
}

#[cfg(test)]
mod tests {
    use super::{super::Wave, *};

    fn piece(kind: Kind, from: f32, to: f32, gain: f32, len: f32) -> Piece {
        Piece {
            kind,
            from,
            to,
            gain,
            len,
            at: 0.0,
            attack: 0.004,
            top: 0.0,
        }
    }

    fn sound(kind: Kind, from: f32, to: f32) -> Sound {
        Sound {
            pieces: vec![piece(kind, from, to, 0.8, 0.2)],
            volume: 0.5,
            ..Sound::default()
        }
    }

    fn seconds(m: &mut Mixer, s: f32) -> Vec<f32> {
        let mut out = vec![0.0; (s * 48_000.0) as usize * 2];
        for block in out.chunks_mut(480) {
            m.fill(block);
        }
        out
    }

    fn loudest(sound: &[f32]) -> f32 {
        sound.iter().fold(0.0, |m, s| m.max(s.abs()))
    }

    #[test]
    fn a_knock_sounds_and_ends() {
        for kind in [
            Kind::Knock(Wave::Sine),
            Kind::Knock(Wave::Square),
            Kind::Note(Wave::Saw),
            Kind::Note(Wave::Triangle),
            Kind::Air,
            Kind::Snap,
        ] {
            let mut m = Mixer::new(48_000);
            assert!(m.silent());
            m.play(sound(kind, 400.0, 200.0));
            let first = seconds(&mut m, 0.1);
            assert!(loudest(&first) > 0.03, "{kind:?}: {}", loudest(&first));
            seconds(&mut m, 0.3);
            assert!(m.silent(), "{kind:?}");
            assert!(loudest(&seconds(&mut m, 0.05)) < 1e-6, "{kind:?}");
        }
    }

    #[test]
    fn a_big_blow_rolls_in_the_hall_and_ends() {
        let mut m = Mixer::new(48_000);
        m.play(Sound {
            hall: Some(1.0),
            volume: 1.0,
            ..sound(Kind::Knock(Wave::Sine), 170.0, 34.0)
        });
        let blow = seconds(&mut m, 0.4);
        assert!(loudest(&blow) <= 1.0);
        let roll = loudest(&seconds(&mut m, 0.3));
        assert!(roll > 0.01, "{roll}");
        seconds(&mut m, 5.0);
        assert!(m.silent());
    }

    #[test]
    fn many_at_once_are_never_too_loud() {
        let mut m = Mixer::new(48_000);
        for _ in 0..60 {
            m.play(sound(Kind::Knock(Wave::Square), 200.0, 100.0));
        }
        assert_eq!(m.playing.len(), MOST);
        assert!(loudest(&seconds(&mut m, 0.3)) <= 1.0);
    }

    #[test]
    fn the_fire_burns_until_told() {
        let mut m = Mixer::new(48_000);
        m.take(Order::Fire(1.0, 1.0));
        seconds(&mut m, 0.5);
        assert!(!m.silent());
        assert!(loudest(&seconds(&mut m, 0.5)) > 0.01);
        m.take(Order::Fire(0.0, 1.0));
        seconds(&mut m, 2.0);
        assert!(m.silent());
    }

    #[test]
    fn bad_numbers_do_no_harm() {
        let mut m = Mixer::new(48_000);
        m.play(Sound {
            pieces: vec![piece(
                Kind::Knock(Wave::Sine),
                f32::NAN,
                -5.0,
                f32::INFINITY,
                1e9,
            )],
            volume: 9.0,
            lowpass: Some(-1.0),
            hall: None,
        });
        assert!(seconds(&mut m, 0.2).iter().all(|s| s.is_finite()));
    }
}
