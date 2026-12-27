//! Sound to frequencies and back for the networks that work on frequencies (DPDFNet).

use std::f32::consts::PI;
use std::sync::Arc;

use realfft::num_complex::Complex32;
use realfft::{ComplexToReal, RealFftPlanner, RealToComplex};

use crate::listen::HOP;

const SIZE: usize = HOP * 2;
/// Real and imaginary parts of 481 frequencies in turn.
pub const NUMBERS: usize = (HOP + 1) * 2;

pub struct Spectrum {
    there: Arc<dyn RealToComplex<f32>>,
    back: Arc<dyn ComplexToReal<f32>>,
    window: Vec<f32>,
    past: Vec<f32>,
    tail: Vec<f32>,
}

impl Default for Spectrum {
    fn default() -> Self {
        let mut plans = RealFftPlanner::new();
        let vorbis = |i: usize| {
            let s = (PI * (i as f32 + 0.5) / SIZE as f32).sin();
            (PI / 2.0 * s * s).sin()
        };
        Self {
            there: plans.plan_fft_forward(SIZE),
            back: plans.plan_fft_inverse(SIZE),
            window: (0..SIZE).map(vorbis).collect(),
            past: vec![0.0; HOP],
            tail: vec![0.0; HOP],
        }
    }
}

impl Spectrum {
    pub fn split(&mut self, piece: &[f32], out: &mut [f32]) {
        let mut frame: Vec<f32> = self.past.iter().chain(piece).copied().collect();
        self.past.copy_from_slice(piece);
        frame
            .iter_mut()
            .zip(&self.window)
            .for_each(|(s, w)| *s *= w);
        let mut bins = vec![Complex32::default(); HOP + 1];
        let _ = self.there.process(&mut frame, &mut bins);
        for (to, bin) in out.as_chunks_mut::<2>().0.iter_mut().zip(bins) {
            to.copy_from_slice(&[bin.re, bin.im]);
        }
    }

    /// The sound comes out one piece later.
    pub fn join(&mut self, numbers: &[f32], out: &mut [f32]) {
        let mut bins: Vec<Complex32> = numbers
            .as_chunks::<2>()
            .0
            .iter()
            .map(|c| Complex32::new(c[0], c[1]))
            .collect();
        bins[0].im = 0.0;
        bins[HOP].im = 0.0;
        let mut frame = vec![0.0; SIZE];
        let _ = self.back.process(&mut bins, &mut frame);
        frame
            .iter_mut()
            .zip(&self.window)
            .for_each(|(s, w)| *s *= w / SIZE as f32);
        for i in 0..HOP {
            out[i] = self.tail[i] + frame[i];
        }
        self.tail.copy_from_slice(&frame[HOP..]);
    }
}
