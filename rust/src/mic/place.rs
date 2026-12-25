//! Where the voice is heard from: one sound becomes two, for the left and the right ear. The far ear
//! hears it later, quieter and duller, because the head is in the way; from afar the voice itself is
//! quiet and the room around it is heard.

use std::f32::consts::PI;

#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct Place {
    /// -1 is the left ear, 1 is the right one.
    pub pan: f32,
    /// 0 is right by the listener, 1 is far away.
    pub distance: f32,
}

/// How much later the far ear hears, seconds.
const HEAD: f32 = 0.000_66;
/// What the far ear hears from the very side: how loud and up to which frequency, Hz.
const SHADOW: f32 = 0.16;
const SHADOW_HZ: f32 = 900.0;
/// From afar: how loud the voice itself and the room are, and up to which frequency the voice is
/// heard, Hz.
const FAR: f32 = 0.14;
const FAR_HZ: f32 = 3_200.0;
const ROOM: f32 = 0.5;
const CLEAR_HZ: f32 = 18_000.0;
/// The voice moves to a new place over about this time, seconds.
const GLIDE: f32 = 0.05;
/// The room: lengths of the ways the sound runs round in it, ms, and how long it lasts, seconds.
const WAYS: [f32; 4] = [23.3, 31.7, 41.9, 53.3];
const LASTS: f32 = 0.9;

/// State of one voice.
#[derive(Debug, Clone)]
pub struct Space {
    rate: f32,
    /// Where the voice is now, on the way to where it is asked to be.
    now: Place,
    past: Vec<f32>,
    at: usize,
    far: f32,
    shadow: [f32; 2],
    room: [Vec<f32>; 4],
    room_at: [usize; 4],
    dull: [f32; 4],
}

/// Fraction of the way per sample of a filter that keeps what is below `hz`.
fn below(hz: f32, rate: f32) -> f32 {
    1.0 - (-2.0 * PI * hz.min(rate * 0.45) / rate).exp()
}

fn mix(from: f32, to: f32, part: f32) -> f32 {
    from + (to - from) * part
}

impl Space {
    pub fn new(rate: u32, place: Place) -> Self {
        let rate = rate.max(8_000) as f32;
        Self {
            rate,
            now: place,
            past: vec![0.0; (rate * HEAD) as usize + 3],
            at: 0,
            far: 0.0,
            shadow: [0.0; 2],
            room: WAYS.map(|ms| vec![0.0; (ms * rate / 1000.0) as usize]),
            room_at: [0; 4],
            dull: [0.0; 4],
        }
    }

    pub fn rate(&self) -> u32 {
        self.rate as u32
    }

    /// The sound that came `late` samples ago.
    fn earlier(&self, late: f32) -> f32 {
        let size = self.past.len();
        let whole = late as usize;
        let one = self.past[(self.at + size - whole) % size];
        let two = self.past[(self.at + size - whole - 1) % size];
        mix(one, two, late - whole as f32)
    }

    /// The room answers with two different sounds, so it is heard all around.
    fn echo(&mut self, x: f32) -> [f32; 2] {
        let mut out = [0.0; 4];
        for (i, o) in out.iter_mut().enumerate() {
            self.dull[i] += (self.room[i][self.room_at[i]] - self.dull[i]) * 0.55;
            *o = self.dull[i] * 10f32.powf(-3.0 * WAYS[i] / 1000.0 / LASTS);
        }
        let all = out.iter().sum::<f32>() / 2.0;
        for i in 0..4 {
            let line = &mut self.room[i];
            line[self.room_at[i]] = x + out[i] - all;
            self.room_at[i] = (self.room_at[i] + 1) % line.len();
        }
        [out[0] - out[2], out[1] - out[3]]
    }

    /// Adds pairs (left, right) for every sample to `out`; `full` is the full-scale value of
    /// `samples`.
    pub fn process(&mut self, samples: &[f32], full: f32, place: Place, out: &mut Vec<i16>) {
        let step = below(1.0 / (2.0 * PI * GLIDE), self.rate);
        let (pan, distance) = (place.pan.clamp(-1.0, 1.0), place.distance.clamp(0.0, 1.0));
        for s in samples {
            self.now.pan += (pan - self.now.pan) * step;
            self.now.distance += (distance - self.now.distance) * step;
            let far = self.now.distance;
            let voice = s / full;
            // Frequencies are heard by their ratio, so the way between two is not a straight line.
            self.far += (voice - self.far)
                * below(CLEAR_HZ * (FAR_HZ / CLEAR_HZ).powf(far.sqrt()), self.rate);
            // Right by the listener nothing is touched.
            let heard = mix(voice, self.far, (far * 20.0).min(1.0)) * FAR.powf(far);
            self.at = (self.at + 1) % self.past.len();
            let at = self.at;
            self.past[at] = heard;
            let room = self.echo(voice * far * ROOM * 0.35);
            let side = (self.now.pan * PI / 2.0).sin();
            for (ear, room) in room.into_iter().enumerate() {
                // How far this ear is on the other side of the head, 0…1.
                let behind = if ear == 0 { side } else { -side }.max(0.0);
                let direct = self.earlier(behind * HEAD * self.rate);
                let low = &mut self.shadow[ear];
                *low += (direct - *low) * below(SHADOW_HZ, self.rate);
                let sound = mix(direct, *low, behind) * SHADOW.powf(behind);
                let sound = (sound + room).clamp(-1.0, 1.0);
                out.push((sound * f32::from(i16::MAX)) as i16);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const RATE: u32 = 48_000;

    /// A tone with overtones, a second long, as the two ears hear it.
    fn heard(place: impl Fn(usize) -> Place, start: Place) -> (Vec<f32>, [Vec<f32>; 2]) {
        let voice: Vec<f32> = (0..RATE as usize)
            .map(|i| {
                let t = 2.0 * PI * i as f32 / RATE as f32;
                0.2 * (220.0 * t).sin() + 0.1 * (1_760.0 * t).sin()
            })
            .collect();
        let mut space = Space::new(RATE, start);
        let mut out = Vec::new();
        for (i, part) in voice.chunks(480).enumerate() {
            space.process(part, 1.0, place(i), &mut out);
        }
        let ear = |n: usize| {
            out.iter()
                .skip(n)
                .step_by(2)
                .map(|s| f32::from(*s) / 32_767.0)
                .collect()
        };
        (voice, [ear(0), ear(1)])
    }

    fn at(pan: f32, distance: f32) -> (Vec<f32>, [Vec<f32>; 2]) {
        let place = Place { pan, distance };
        heard(|_| place, place)
    }

    fn db(s: &[f32]) -> f32 {
        let s = &s[s.len() / 2..];
        10.0 * (s.iter().map(|v| v * v).sum::<f32>() / s.len() as f32).log10()
    }

    #[test]
    fn right_in_front_the_voice_is_untouched() {
        let (voice, ears) = at(0.0, 0.0);
        for ear in ears {
            assert!(voice.iter().zip(&ear).all(|(a, b)| (a - b).abs() < 1e-3));
        }
    }

    #[test]
    fn from_a_side_the_near_ear_hears_better() {
        let (voice, [left, right]) = at(1.0, 0.0);
        assert!((db(&right) - db(&voice)).abs() < 0.1);
        assert!(db(&right) - db(&left) > 12.0, "{}", db(&right) - db(&left));
        let (_, [other, _]) = at(-1.0, 0.0);
        assert_eq!(other, right, "the other side is the same");
        // The far ear is late by 0.66 ms.
        let start = |s: &[f32]| s.iter().position(|v| v.abs() > 1e-4);
        let late = start(&left).zip(start(&right)).map(|(l, r)| l - r);
        assert!(late.is_some_and(|l| (25..45).contains(&l)), "{late:?}");
        let (_, [left, right]) = at(0.5, 0.0);
        let gap = db(&right) - db(&left);
        assert!((6.0..14.0).contains(&gap), "{gap}");
    }

    #[test]
    fn from_afar_it_is_quiet_and_the_room_is_heard() {
        let (_, near) = at(0.0, 0.0);
        let (_, middle) = at(0.0, 0.5);
        let (_, far) = at(0.0, 1.0);
        assert!(db(&near[0]) - db(&middle[0]) > 4.0);
        assert!(db(&middle[0]) - db(&far[0]) > 3.0);
        assert!(db(&far[0]) > -45.0, "still heard: {}", db(&far[0]));
        assert_ne!(far[0], far[1], "the room is around");
    }

    #[test]
    fn moving_is_smooth() {
        let (voice, ears) = heard(
            |i| Place {
                pan: if i / 10 % 2 == 0 { -1.0 } else { 1.0 },
                distance: (i % 7) as f32 / 7.0,
            },
            Place::default(),
        );
        let rough = |s: &[f32]| s.windows(2).fold(0.0f32, |m, w| m.max((w[1] - w[0]).abs()));
        for ear in ears {
            assert!(rough(&ear) < rough(&voice) * 1.4, "{}", rough(&ear));
        }
    }
}
