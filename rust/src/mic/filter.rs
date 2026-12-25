//! Frequency filters of the microphone: the low cut and the equalizer.

use std::f32::consts::PI;

use super::dsp::EQ_MAX;

/// Low cut: frequencies below `hz` fall by `slope` dB per octave (6, 12, 24 or 48).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LowCut {
    pub hz: f32,
    pub slope: u32,
}

/// An equalizer point: around `hz` the sound changes by `gain_db`; the bigger `q`, the narrower
/// the place.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Band {
    pub hz: f32,
    pub gain_db: f32,
    pub q: f32,
}

/// Coefficients of a second order filter: `b0 b1 b2 a1 a2`.
type Shape = [f32; 5];

/// The steepest low cut is four filters in a row.
const CUTS: usize = 4;
const FLAT: Shape = [1.0, 0.0, 0.0, 0.0, 0.0];

fn angle(hz: f32, rate: f32) -> f32 {
    2.0 * PI * hz.clamp(10.0, rate * 0.45) / rate
}

fn high_pass(hz: f32, q: f32, rate: f32) -> Shape {
    let w = angle(hz, rate);
    let alpha = w.sin() / (2.0 * q);
    let a0 = 1.0 + alpha;
    let b = (1.0 + w.cos()) / 2.0 / a0;
    [b, -2.0 * b, b, -2.0 * w.cos() / a0, (1.0 - alpha) / a0]
}

/// The gentlest one, of the first order.
fn gentle_high_pass(hz: f32, rate: f32) -> Shape {
    let k = (angle(hz, rate) / 2.0).tan();
    let b = 1.0 / (1.0 + k);
    [b, -b, 0.0, (k - 1.0) * b, 0.0]
}

fn peaking(band: Band, rate: f32) -> Shape {
    // A slower stream has no such frequencies at all.
    if band.hz >= rate * 0.45 {
        return FLAT;
    }
    let w = angle(band.hz, rate);
    let a = 10f32.powf(band.gain_db / 40.0);
    let alpha = w.sin() / (2.0 * band.q.max(0.1));
    let a0 = 1.0 + alpha / a;
    let middle = -2.0 * w.cos() / a0;
    [
        (1.0 + alpha * a) / a0,
        middle,
        (1.0 - alpha * a) / a0,
        middle,
        (1.0 - alpha / a) / a0,
    ]
}

/// All filters for the settings, unused places are empty.
fn shapes(
    cut: Option<LowCut>,
    eq: &[Option<Band>; EQ_MAX],
    rate: f32,
) -> [Option<Shape>; CUTS + EQ_MAX] {
    let mut out = [None; CUTS + EQ_MAX];
    if let Some(cut) = cut {
        let count = (cut.slope / 12).min(CUTS as u32) as usize;
        if count == 0 {
            out[0] = Some(gentle_high_pass(cut.hz, rate));
        }
        for (i, place) in out.iter_mut().take(count).enumerate() {
            // Butterworth: together the filters have no hump at the cut.
            let turn = PI * (2 * i + 1) as f32 / (4 * count) as f32;
            *place = Some(high_pass(cut.hz, 1.0 / (2.0 * turn.cos()), rate));
        }
    }
    for (place, band) in out[CUTS..].iter_mut().zip(eq) {
        *place = band.map(|b| peaking(b, rate));
    }
    out
}

/// The filters of one sound stream.
#[derive(Debug, Clone)]
pub struct Filters {
    rate: f32,
    cut: Option<LowCut>,
    eq: [Option<Band>; EQ_MAX],
    shapes: [Option<Shape>; CUTS + EQ_MAX],
    /// The last two inputs and outputs of every filter.
    past: [[f32; 4]; CUTS + EQ_MAX],
}

impl Filters {
    pub fn new(rate: f32) -> Self {
        Self {
            rate,
            cut: None,
            eq: [None; EQ_MAX],
            shapes: [None; CUTS + EQ_MAX],
            past: [[0.0; 4]; CUTS + EQ_MAX],
        }
    }

    pub fn set(&mut self, cut: Option<LowCut>, eq: &[Option<Band>; EQ_MAX]) {
        if self.cut == cut && self.eq == *eq {
            return;
        }
        (self.cut, self.eq) = (cut, *eq);
        self.shapes = shapes(cut, eq, self.rate);
        for (past, shape) in self.past.iter_mut().zip(&self.shapes) {
            if shape.is_none() {
                *past = [0.0; 4];
            }
        }
    }

    pub fn process(&mut self, samples: &mut [f32]) {
        for (shape, past) in self.shapes.iter().zip(&mut self.past) {
            let Some([b0, b1, b2, a1, a2]) = shape else {
                continue;
            };
            let [mut x1, mut x2, mut y1, mut y2] = *past;
            for s in samples.iter_mut() {
                let x = *s;
                let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
                (x2, x1, y2, y1) = (x1, x, y1, y);
                *s = y;
            }
            *past = [x1, x2, y1, y2];
        }
    }
}

/// How the filters change the frequencies `hz`, dB.
pub fn response(cut: Option<LowCut>, eq: &[Option<Band>; EQ_MAX], hz: &[f32]) -> Vec<f32> {
    const RATE: f32 = 48_000.0;
    let shapes = shapes(cut, eq, RATE);
    hz.iter()
        .map(|hz| {
            let w = 2.0 * PI * hz / RATE;
            // In `f32` the sums at low frequencies lose all their digits.
            let size = |a: f32, b: f32, c: f32| {
                let (a, b, c, w) = (f64::from(a), f64::from(b), f64::from(c), f64::from(w));
                let re = a + b * w.cos() + c * (2.0 * w).cos();
                let im = b * w.sin() + c * (2.0 * w).sin();
                re * re + im * im
            };
            shapes
                .iter()
                .flatten()
                .map(|[b0, b1, b2, a1, a2]| {
                    let ratio = size(*b0, *b1, *b2) / size(1.0, *a1, *a2).max(1e-18);
                    10.0 * ratio.max(1e-12).log10() as f32
                })
                .sum()
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    const RATE: f32 = 48_000.0;

    /// The change of a steady tone, dB.
    fn change(cut: Option<LowCut>, eq: &[Option<Band>; EQ_MAX], hz: f32) -> f32 {
        let mut s: Vec<f32> = (0..RATE as usize)
            .map(|i| 0.5 * (2.0 * PI * hz * i as f32 / RATE).sin())
            .collect();
        let mut filters = Filters::new(RATE);
        filters.set(cut, eq);
        filters.process(&mut s);
        let peak = s[s.len() / 2..].iter().fold(0f32, |m, v| m.max(v.abs()));
        20.0 * (peak / 0.5).max(1e-6).log10()
    }

    #[test]
    fn low_cut_follows_frequency_and_slope() {
        let cut = |hz, slope| Some(LowCut { hz, slope });
        let none = [None; EQ_MAX];
        for slope in [6, 12, 24, 48] {
            assert!((change(cut(100.0, slope), &none, 100.0) + 3.0).abs() < 0.3);
            assert!(change(cut(100.0, slope), &none, 1_000.0).abs() < 0.1);
            // Right under the cut the gentle one falls a little faster than further on.
            let octave = change(cut(200.0, slope), &none, 100.0);
            assert!((octave + slope as f32).abs() < 1.1, "{slope}: {octave}");
        }
    }

    #[test]
    fn equalizer_point_changes_only_its_place() {
        let mut eq = [None; EQ_MAX];
        eq[0] = Some(Band {
            hz: 1_000.0,
            gain_db: -36.0,
            q: 8.0,
        });
        eq[1] = Some(Band {
            hz: 5_000.0,
            gain_db: 6.0,
            q: 2.0,
        });
        assert!((change(None, &eq, 1_000.0) + 36.0).abs() < 1.0);
        assert!((change(None, &eq, 5_000.0) - 6.0).abs() < 0.3);
        assert!(change(None, &eq, 200.0).abs() < 0.3);
    }

    #[test]
    fn drawn_curve_is_what_the_sound_gets() {
        let mut eq = [None; EQ_MAX];
        eq[3] = Some(Band {
            hz: 400.0,
            gain_db: -12.0,
            q: 1.0,
        });
        let cut = Some(LowCut {
            hz: 150.0,
            slope: 24,
        });
        let hz = [80.0, 150.0, 300.0, 400.0, 3_000.0];
        for (hz, drawn) in hz.iter().zip(response(cut, &eq, &hz)) {
            let real = change(cut, &eq, *hz);
            assert!((real - drawn).abs() < 0.3, "{hz} Hz: {real} and {drawn}");
        }
    }
}
