//! Reads the sound of a voice or a video message: AAC in an MP4 file, as the app records it.

use std::fs::File;
use std::path::Path;

use symphonia::core::audio::{AudioBufferRef, SampleBuffer};
use symphonia::core::codecs::DecoderOptions;
use symphonia::core::errors::Error;
use symphonia::core::formats::FormatOptions;
use symphonia::core::io::MediaSourceStream;
use symphonia::core::meta::MetadataOptions;
use symphonia::core::probe::Hint;

use super::broken;
use crate::error::CoreResult;

/// Samples in a second of what [`read`] gives, one channel.
pub const RATE: usize = 16_000;

/// Gives the sound of a file in pieces.
pub fn read(path: &Path, to: &mut dyn FnMut(&[f32])) -> CoreResult<()> {
    let file = MediaSourceStream::new(
        Box::new(File::open(path).map_err(broken)?),
        Default::default(),
    );
    let mut format = symphonia::default::get_probe()
        .format(
            &Hint::new(),
            file,
            &FormatOptions::default(),
            &MetadataOptions::default(),
        )
        .map_err(broken)?
        .format;
    // A picture has no sample rate.
    let track = format
        .tracks()
        .iter()
        .find(|t| t.codec_params.sample_rate.is_some())
        .ok_or_else(|| broken("no sound in the file"))?;
    let id = track.id;
    let mut decoder = symphonia::default::get_codecs()
        .make(&track.codec_params, &DecoderOptions::default())
        .map_err(broken)?;
    let mut slower: Option<Slower> = None;
    loop {
        let packet = match format.next_packet() {
            Ok(p) if p.track_id() == id => p,
            Ok(_) => continue,
            // The end of the file is an error too; what is cut short is read up to the cut.
            Err(Error::IoError(_)) => return Ok(()),
            Err(e) => return Err(broken(e)),
        };
        match decoder.decode(&packet) {
            Ok(sound) => {
                let (pcm, rate) = mono(sound);
                let slower = match &mut slower {
                    Some(s) if s.from == rate => s,
                    other => other.insert(Slower::new(rate)),
                };
                to(&slower.next(&pcm));
            }
            // A damaged piece is skipped.
            Err(Error::DecodeError(_)) => {}
            Err(e) => return Err(broken(e)),
        }
    }
}

fn mono(sound: AudioBufferRef) -> (Vec<f32>, u32) {
    let spec = *sound.spec();
    let channels = spec.channels.count().max(1);
    let mut all = SampleBuffer::<f32>::new(sound.capacity() as u64, spec);
    all.copy_interleaved_ref(sound);
    #[allow(clippy::cast_precision_loss)]
    let pcm = all
        .samples()
        .chunks(channels)
        .map(|c| c.iter().sum::<f32>() / channels as f32)
        .collect();
    (pcm, spec.rate)
}

/// Brings the sound to [`RATE`]: every new sample is a sum of its neighbours under a window, what
/// is too high for the new rate is cut off.
struct Slower {
    from: u32,
    /// The sound that is still needed.
    kept: Vec<f32>,
    /// Where the next sample is, counted in `kept`.
    at: f64,
}

/// Half the width of the window in samples of the slower of the two rates.
const REACH: f64 = 12.0;

impl Slower {
    fn new(from: u32) -> Self {
        Self {
            from,
            kept: Vec::new(),
            at: 0.0,
        }
    }

    #[allow(
        clippy::cast_precision_loss,
        clippy::cast_possible_truncation,
        clippy::cast_sign_loss
    )]
    fn next(&mut self, pcm: &[f32]) -> Vec<f32> {
        if self.from as usize == RATE {
            return pcm.to_vec();
        }
        self.kept.extend_from_slice(pcm);
        let step = f64::from(self.from) / RATE as f64;
        let scale = step.max(1.0);
        let reach = REACH * scale;
        let mut out = Vec::with_capacity((pcm.len() as f64 / step) as usize + 1);
        while self.at + reach < self.kept.len() as f64 {
            let first = (self.at - reach).ceil().max(0.0) as usize;
            let (mut sum, mut weight) = (0.0, 0.0);
            for (i, s) in self.kept[first..].iter().enumerate() {
                let x = ((first + i) as f64 - self.at) / scale;
                if x >= REACH {
                    break;
                }
                let w = window(x);
                sum += f64::from(*s) * w;
                weight += w;
            }
            out.push((sum / weight) as f32);
            self.at += step;
        }
        let done = ((self.at - reach).max(0.0) as usize).min(self.kept.len());
        self.kept.drain(..done);
        self.at -= done as f64;
        out
    }
}

fn window(x: f64) -> f64 {
    use std::f64::consts::PI;
    let sinc = if x.abs() < 1e-9 {
        1.0
    } else {
        (PI * x).sin() / (PI * x)
    };
    sinc * (0.5 + 0.5 * (PI * x / REACH).cos())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[allow(clippy::cast_precision_loss)]
    fn tone(hz: f32) -> f32 {
        let pcm: Vec<f32> = (0..48_000)
            .map(|i| (i as f32 * hz * std::f32::consts::TAU / 48_000.0).sin())
            .collect();
        let mut s = Slower::new(48_000);
        let out: Vec<f32> = pcm.chunks(1_024).flat_map(|c| s.next(c)).collect();
        assert!((15_900..=16_000).contains(&out.len()), "{}", out.len());
        out[1_000..15_000]
            .iter()
            .copied()
            .map(f32::abs)
            .fold(0.0, f32::max)
    }

    #[test]
    fn a_voice_stays_and_what_is_too_high_goes() {
        assert!((tone(1_000.0) - 1.0).abs() < 0.02);
        assert!(tone(12_000.0) < 0.01);
    }
}
