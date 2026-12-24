//! A sample of the own voice: every way of processing can be tried on it. Kept only on this
//! computer, as the microphone gave it.

use std::f32::consts::PI;
use std::io;
use std::path::Path;

use super::filter::Band;
use super::spectrum::fourier;

pub const RATE: u32 = 48_000;
/// 10 ms.
const PIECE: usize = RATE as usize / 100;
/// Longer than this nobody listens to, samples.
const LONGEST: usize = RATE as usize * 60;

/// Without the silence around the words.
pub fn trim(sound: &[f32]) -> &[f32] {
    /// How much quieter than the loudest place is not a voice; pieces kept before and after.
    const QUIET: f32 = 0.03;
    const BEFORE: usize = 20;
    const AFTER: usize = 35;

    let loud = |s: &[f32]| s.iter().fold(0.0f32, |m, v| m.max(v.abs()));
    let floor = loud(sound) * QUIET;
    let mut voiced = sound
        .chunks(PIECE)
        .enumerate()
        .filter(|(_, p)| loud(p) > floor)
        .map(|(i, _)| i);
    let Some(first) = voiced.next() else {
        return &[];
    };
    let last = voiced.next_back().unwrap_or(first);
    let from = first.saturating_sub(BEFORE) * PIECE;
    let to = ((last + 1 + AFTER) * PIECE).min(sound.len());
    &sound[from..to]
}

/// Save as a WAV file; `more`: after what is already there.
pub fn save(path: &Path, sound: &[f32], more: bool) -> io::Result<()> {
    let mut all = if more { load(path)? } else { Vec::new() };
    all.extend_from_slice(sound);
    all.truncate(LONGEST);
    let size = all.len() as u32 * 4;
    let mut out = Vec::with_capacity(44 + size as usize);
    out.extend_from_slice(b"RIFF");
    out.extend_from_slice(&(36 + size).to_le_bytes());
    out.extend_from_slice(b"WAVEfmt ");
    out.extend_from_slice(&16u32.to_le_bytes());
    // Numbers with a point, one channel.
    out.extend_from_slice(&3u16.to_le_bytes());
    out.extend_from_slice(&1u16.to_le_bytes());
    out.extend_from_slice(&RATE.to_le_bytes());
    out.extend_from_slice(&(RATE * 4).to_le_bytes());
    out.extend_from_slice(&4u16.to_le_bytes());
    out.extend_from_slice(&32u16.to_le_bytes());
    out.extend_from_slice(b"data");
    out.extend_from_slice(&size.to_le_bytes());
    out.extend(all.iter().flat_map(|s| s.to_le_bytes()));
    if let Some(folder) = path.parent() {
        std::fs::create_dir_all(folder)?;
    }
    std::fs::write(path, out)
}

/// Read what [`save`] wrote.
pub fn load(path: &Path) -> io::Result<Vec<f32>> {
    let bytes = std::fs::read(path)?;
    let damaged = || io::Error::new(io::ErrorKind::InvalidData, "not a sample");
    if bytes.get(..4) != Some(b"RIFF") || bytes.get(36..40) != Some(b"data") {
        return Err(damaged());
    }
    let sound = bytes.get(44..).ok_or_else(damaged)?;
    Ok(sound
        .as_chunks::<4>()
        .0
        .iter()
        .map(|b| f32::from_le_bytes(*b))
        .map(|s| if s.is_finite() { s } else { 0.0 })
        .collect())
}

/// Volume of ordinary speech by octave, dB: the average over many people and languages
/// (Byrne and others, 1994).
const SPEECH: [(f32, f32); 7] = [
    (125.0, 61.3),
    (250.0, 64.6),
    (500.0, 66.4),
    (1_000.0, 59.6),
    (2_000.0, 54.7),
    (4_000.0, 50.5),
    (8_000.0, 48.6),
];

/// What equalizer brings this voice in this microphone closer to ordinary speech. Only halfway and
/// only a little: a voice must stay itself.
pub fn tone(sound: &[f32]) -> Vec<Band> {
    const SIZE: usize = 2_048;
    const SHARE: f32 = 0.5;
    const MOST: f32 = 5.0;

    let mut power = vec![0.0f32; SIZE / 2];
    let mut im = vec![0.0; SIZE];
    for frame in trim(sound).as_chunks::<SIZE>().0 {
        let mut re: Vec<f32> = frame
            .iter()
            .enumerate()
            .map(|(i, s)| s * (0.5 - 0.5 * (2.0 * PI * i as f32 / SIZE as f32).cos()))
            .collect();
        im.fill(0.0);
        fourier(&mut re, &mut im);
        for (i, to) in power.iter_mut().enumerate() {
            *to += re[i] * re[i] + im[i] * im[i];
        }
    }
    let half = std::f32::consts::SQRT_2;
    let differs = SPEECH.map(|(hz, usual)| {
        let bin = |hz: f32| (hz * SIZE as f32 / RATE as f32) as usize;
        let heard: f32 = power[bin(hz / half)..bin(hz * half).min(SIZE / 2)]
            .iter()
            .sum();
        usual - 10.0 * (heard + 1e-12).log10()
    });
    if power.iter().sum::<f32>() <= 0.0 {
        return Vec::new();
    }
    // The volume is not the business of the equalizer: only the difference between octaves.
    let middle = differs[1..5].iter().sum::<f32>() / 4.0;
    SPEECH
        .iter()
        .zip(differs)
        .map(|((hz, _), d)| {
            // Low voices and high ones differ there by nature.
            let most = if *hz < 200.0 { 1.0 } else { MOST };
            Band {
                hz: *hz,
                gain_db: ((d - middle) * SHARE).clamp(-MOST, most).round(),
                q: 1.0,
            }
        })
        .filter(|b| b.gain_db != 0.0)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sine(hz: f32, level: f32, seconds: f32) -> Vec<f32> {
        (0..(RATE as f32 * seconds) as usize)
            .map(|i| level * (2.0 * PI * hz * i as f32 / RATE as f32).sin())
            .collect()
    }

    #[test]
    fn silence_around_words_is_cut() {
        let mut sound = vec![0.0; RATE as usize];
        sound.extend(sine(300.0, 0.3, 1.0));
        sound.extend(vec![0.0; RATE as usize]);
        assert_eq!(trim(&sound).len(), RATE as usize + PIECE * 55);
        assert!(trim(&[0.0; 5_000]).is_empty());
    }

    #[test]
    fn a_sample_is_saved_and_continued() {
        let folder = std::env::temp_dir().join(crate::crypto::random_id());
        let path = folder.join("mic").join("voice.wav");
        save(&path, &[0.1, -0.2], false).expect("save");
        save(&path, &[0.3], true).expect("save");
        assert_eq!(load(&path).expect("load"), [0.1, -0.2, 0.3]);
        save(&path, &[0.5], false).expect("save");
        assert_eq!(load(&path).expect("load"), [0.5]);
        std::fs::write(&path, b"something else").expect("write");
        assert!(load(&path).is_err());
        std::fs::remove_dir_all(folder).expect("remove");
    }

    #[test]
    fn tone_evens_out_what_the_microphone_adds() {
        let voice = |high: f32| {
            let mut sum = vec![0.0; RATE as usize * 2];
            for (hz, usual) in SPEECH {
                let up = if hz > 3_000.0 { high } else { 0.0 };
                let level = 10f32.powf((usual + up - 80.0) / 20.0);
                for (to, s) in sum.iter_mut().zip(sine(hz, level, 2.0)) {
                    *to += s;
                }
            }
            sum
        };
        assert!(tone(&voice(0.0)).is_empty(), "{:?}", tone(&voice(0.0)));
        // A dull microphone gets a little brighter, a sharp one a little softer.
        for (added, wanted) in [(-6.0, 3.0), (6.0, -3.0), (-30.0, 5.0)] {
            let bands = tone(&voice(added));
            assert_eq!(bands.len(), 2, "{bands:?}");
            assert!(bands.iter().all(|b| b.hz > 3_000.0 && b.gain_db == wanted));
        }
        assert!(tone(&[]).is_empty());
    }
}
