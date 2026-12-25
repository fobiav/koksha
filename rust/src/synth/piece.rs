use std::f32::consts::TAU;

/// Shape of a tone.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Wave {
    Sine,
    Triangle,
    Square,
    Saw,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    /// A tone that is loud at once and fades: `from` → `to` Hz.
    Knock(Wave),
    /// An even tone of a tune.
    Note(Wave),
    /// Soft noise with everything above `from` → `to` Hz cut off.
    Air,
    /// A short click of bright noise under `from` Hz.
    Snap,
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Piece {
    pub kind: Kind,
    pub from: f32,
    pub to: f32,
    pub gain: f32,
    /// Seconds.
    pub len: f32,
    /// When it starts, seconds.
    pub at: f32,
    /// How long it grows to its loudest, seconds.
    pub attack: f32,
    /// Hz at the loudest moment of a slowly growing noise; 0: goes straight from `from` to `to`.
    pub top: f32,
}

/// Numbers from outside cannot make it endless or deafening.
impl Piece {
    pub fn sane(mut self) -> Self {
        let within = |v: f32, or: f32, low: f32, high: f32| {
            if v.is_finite() {
                v.clamp(low, high)
            } else {
                or
            }
        };
        self.from = within(self.from, 200.0, 20.0, 16_000.0);
        self.to = within(self.to, self.from, 20.0, 16_000.0);
        self.gain = within(self.gain, 0.0, 0.0, 2.0);
        self.len = within(self.len, 0.1, 0.005, 3.0);
        self.at = within(self.at, 0.0, 0.0, 4.0);
        self.attack = within(self.attack, 0.004, 0.001, self.len);
        self.top = within(self.top, 0.0, 0.0, 16_000.0);
        self
    }
}

/// Quick random numbers -1…1.
pub struct Noise(u32);

impl Noise {
    pub fn new(seed: u32) -> Self {
        Self(seed | 1)
    }

    pub fn next(&mut self) -> f32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 17;
        self.0 ^= self.0 << 5;
        self.0 as f32 / u32::MAX as f32 * 2.0 - 1.0
    }
}

/// A filter of the second order that cuts off the high (or the low).
#[derive(Clone, Copy, Default)]
pub struct Cut {
    b: [f32; 3],
    a: [f32; 2],
    x: [f32; 2],
    y: [f32; 2],
}

impl Cut {
    pub fn above(&mut self, hz: f32, rate: f32) {
        let (cos, alpha) = Self::angle(hz, rate);
        let b = (1.0 - cos) / 2.0;
        self.set([b, 2.0 * b, b], cos, alpha);
    }

    pub fn below(&mut self, hz: f32, rate: f32) {
        let (cos, alpha) = Self::angle(hz, rate);
        let b = f32::midpoint(1.0, cos);
        self.set([b, -2.0 * b, b], cos, alpha);
    }

    fn angle(hz: f32, rate: f32) -> (f32, f32) {
        let w = TAU * (hz / rate).min(0.49);
        (w.cos(), w.sin() / 2.1)
    }

    fn set(&mut self, b: [f32; 3], cos: f32, alpha: f32) {
        let a0 = 1.0 + alpha;
        self.b = b.map(|v| v / a0);
        self.a = [-2.0 * cos / a0, (1.0 - alpha) / a0];
    }

    pub fn pass(&mut self, x: f32) -> f32 {
        let y = self.b[0] * x + self.b[1] * self.x[0] + self.b[2] * self.x[1]
            - self.a[0] * self.y[0]
            - self.a[1] * self.y[1];
        self.x = [x, self.x[0]];
        self.y = [y, self.y[0]];
        y
    }
}

/// How often the slow things (the cut-off of a filter) are counted, samples.
const STEP: u32 = 32;

/// A piece that is sounding.
pub struct Voice {
    piece: Piece,
    /// Samples since the sound began.
    n: u32,
    phase: f32,
    soft: f32,
    cut: Cut,
    low: Cut,
}

impl Voice {
    pub fn new(piece: Piece) -> Self {
        Self {
            piece: piece.sane(),
            n: 0,
            phase: 0.0,
            soft: 0.0,
            cut: Cut::default(),
            low: Cut::default(),
        }
    }

    /// Notes go on a little after their end, so that they do not click.
    const TAIL: f32 = 0.03;

    pub fn done(&self, rate: f32) -> bool {
        self.n as f32 / rate > self.piece.at + self.piece.len + Self::TAIL
    }

    pub fn next(&mut self, rate: f32, noise: &mut Noise) -> f32 {
        let p = self.piece;
        let t = self.n as f32 / rate - p.at;
        let step = self.n.is_multiple_of(STEP);
        self.n += 1;
        if t < 0.0 {
            return 0.0;
        }
        match p.kind {
            Kind::Knock(wave) => {
                let hz = p.from * (p.to / p.from).powf((t / (p.len * 0.7)).min(1.0));
                self.tone(wave, hz, rate) * fading(p, t)
            }
            Kind::Note(wave) => {
                let hz = p.from + (p.to - p.from) * (t / p.len).min(1.0);
                self.tone(wave, hz, rate) * even(p, t)
            }
            Kind::Air => {
                if step {
                    let hz = if p.top > 0.0 && t < p.attack {
                        p.from * (p.top / p.from).powf(t / p.attack)
                    } else {
                        let from = if p.top > 0.0 { p.top } else { p.from };
                        let since = if p.top > 0.0 { p.attack } else { 0.0 };
                        let share = ((t - since) / (p.len - since).max(0.001)).min(1.0);
                        from * (p.to / from).powf(share)
                    };
                    self.cut.above(hz, rate);
                }
                self.soft = self.soft * 0.86 + noise.next() * 0.14;
                self.cut.pass(self.soft * 3.2) * fading(p, t)
            }
            Kind::Snap => {
                if step {
                    self.cut.above(p.from, rate);
                    self.low.below(700.0, rate);
                }
                let sound = self.low.pass(noise.next() * 0.8);
                self.cut.pass(sound)
                    * p.gain
                    * (0.001 / p.gain.max(0.001)).powf((t / p.len).min(1.0))
            }
        }
    }

    fn tone(&mut self, wave: Wave, hz: f32, rate: f32) -> f32 {
        let step = hz / rate;
        let at = self.phase;
        self.phase = (at + step).fract();
        match wave {
            Wave::Sine => (at * TAU).sin(),
            Wave::Triangle => {
                let q = (at + 0.25).fract();
                1.0 - (q * 4.0 - 2.0).abs()
            }
            // The corners are rounded: bare ones would whistle with notes of their own.
            Wave::Square => {
                let flat = if at < 0.5 { 1.0 } else { -1.0 };
                flat + corner(at, step) - corner((at + 0.5).fract(), step)
            }
            Wave::Saw => at * 2.0 - 1.0 - corner(at, step),
        }
    }
}

fn corner(at: f32, step: f32) -> f32 {
    if at < step {
        let x = at / step;
        2.0 * x - x * x - 1.0
    } else if at > 1.0 - step {
        let x = (at - 1.0) / step;
        x * x + 2.0 * x + 1.0
    } else {
        0.0
    }
}

/// Loud at once (or after `attack`), then ever quieter.
fn fading(p: Piece, t: f32) -> f32 {
    if t < p.attack {
        p.gain * t / p.attack
    } else {
        let share = ((t - p.attack) / (p.len - p.attack).max(0.001)).min(1.0);
        let ear = p.gain * (0.0008 / p.gain.max(0.0008)).powf(share);
        // The end is not cut off.
        ear * (1.0 - ((t - p.len) / Voice::TAIL).clamp(0.0, 1.0))
    }
}

/// A note of a console: full, a little quieter from the middle, and gone.
fn even(p: Piece, t: f32) -> f32 {
    let half = p.len / 2.0;
    let level = if t < 0.006 {
        t / 0.006
    } else if t < half {
        1.0 - 0.25 * ((t - half + 0.004) / 0.004).clamp(0.0, 1.0)
    } else {
        0.75 * (1.0 - (t - half) / (p.len + Voice::TAIL - half)).max(0.0)
    };
    p.gain * level
}
