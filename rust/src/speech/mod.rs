//! Voice messages: what the wave in the bubble looks like and what was said. Everything happens on
//! this device, the sound goes nowhere. Speech is recognised by TinyASR (`rust/tinyasr`, read from
//! a model of 40 MB that [`model`] downloads when it is first needed).

pub mod model;
mod sound;

use std::path::Path;

use tinyasr::{DEFAULT_BEAM, Models, Transcription, Word, lid};

use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// The model knows these languages.
const LANGUAGES: [&str; 3] = ["ru", "uk", "en"];
/// The language is found by the beginning of a message, in samples.
const BEGINNING: usize = 60 * sound::RATE;
/// A guess less sure than this is worse than the language of the app.
const SURE: f32 = 0.4;

fn broken(message: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Io, message.to_string())
}

/// How loud a message is from its beginning to its end.
#[derive(Debug, Clone, PartialEq)]
pub struct Wave {
    /// From 0 to 1, the loudest place is 1.
    pub levels: Vec<f32>,
    pub seconds: f64,
}

/// Peaks are collected for every such piece, in samples.
const PIECE: usize = sound::RATE / 50;

/// The wave of a sound file in `bars` levels.
pub fn wave(path: &Path, bars: usize) -> CoreResult<Wave> {
    let (mut peaks, mut samples) = (Vec::new(), 0);
    sound::read(path, &mut |pcm| {
        for s in pcm {
            if samples % PIECE == 0 {
                peaks.push(0_f32);
            }
            if let Some(last) = peaks.last_mut() {
                *last = last.max(s.abs());
            }
            samples += 1;
        }
    })?;
    #[allow(clippy::cast_precision_loss)]
    let seconds = samples as f64 / sound::RATE as f64;
    Ok(Wave {
        levels: levels(&peaks, bars),
        seconds,
    })
}

fn levels(peaks: &[f32], bars: usize) -> Vec<f32> {
    let top = peaks.iter().copied().fold(0.0, f32::max).max(0.001);
    (0..bars)
        .map(|i| {
            let from = i * peaks.len() / bars;
            let to = ((i + 1) * peaks.len() / bars).max(from + 1);
            let piece = peaks.get(from..to).unwrap_or_default();
            piece.iter().copied().fold(0.0, f32::max) / top
        })
        .collect()
}

/// What is said in a sound file; empty if there is no speech. `dir` holds the model. `language` is
/// used when the speech itself does not show which one it is.
pub fn text(path: &Path, dir: &Path, language: &str) -> CoreResult<String> {
    let files = model::Files::open(dir)?;
    let threads = std::thread::available_parallelism()
        .map_or(1, |n| n.get() / 2)
        .clamp(1, 4);
    let mut speech = Models::load_file(&files.speech, &files.voice).map_err(broken)?;
    speech
        .set_para_file(Some(&files.paragraphs))
        .map_err(broken)?;
    speech.set_threads(threads);

    let mut run = Run {
        models: &speech,
        recognition: None,
        beginning: Vec::new(),
        words: Vec::new(),
        failed: None,
    };
    let language = |beginning: &[f32]| -> CoreResult<String> {
        let mut model = lid::Model::from_file(&files.languages).map_err(broken)?;
        model
            .set_vad(&std::fs::read(&files.voice).map_err(broken)?)
            .map_err(broken)?;
        model.set_threads(threads);
        Ok(chosen(model.detect(beginning, &LANGUAGES), language))
    };
    sound::read(path, &mut |pcm| run.hear(pcm, &language))?;
    run.end(&language)?;
    Ok(joined(&run.words))
}

/// The language that was heard, if that is sure enough, or the usual one.
fn chosen(heard: Option<(String, f32)>, usual: &str) -> String {
    match heard {
        Some((l, p)) if p >= SURE || !LANGUAGES.contains(&usual) => l,
        _ if LANGUAGES.contains(&usual) => usual.to_owned(),
        _ => LANGUAGES[0].to_owned(),
    }
}

fn joined(words: &[Word]) -> String {
    let mut out = String::new();
    for w in words {
        if !(w.join || out.is_empty() || out.ends_with('\n') || w.text.starts_with('\n')) {
            out.push(' ');
        }
        out.push_str(&w.text);
    }
    out.trim().to_owned()
}

/// A message on its way through the recognition: first its beginning is collected, to find the
/// language.
struct Run<'m> {
    models: &'m Models,
    recognition: Option<Transcription<'m>>,
    beginning: Vec<f32>,
    words: Vec<Word>,
    failed: Option<CoreError>,
}

impl Run<'_> {
    fn hear(&mut self, pcm: &[f32], language: &dyn Fn(&[f32]) -> CoreResult<String>) {
        if self.failed.is_some() {
            return;
        }
        if let Some(r) = &mut self.recognition {
            r.push(pcm);
            self.words.extend(r.by_ref().flatten());
            return;
        }
        self.beginning.extend_from_slice(pcm);
        if self.beginning.len() >= BEGINNING {
            self.failed = self.start(language).err();
        }
    }

    fn start(&mut self, language: &dyn Fn(&[f32]) -> CoreResult<String>) -> CoreResult<()> {
        let beginning = std::mem::take(&mut self.beginning);
        let language = language(&beginning)?;
        let r = self
            .recognition
            .insert(Transcription::new(self.models, &language, DEFAULT_BEAM).map_err(broken)?);
        r.push(&beginning);
        self.words.extend(r.by_ref().flatten());
        Ok(())
    }

    fn end(&mut self, language: &dyn Fn(&[f32]) -> CoreResult<String>) -> CoreResult<()> {
        if let Some(e) = self.failed.take() {
            return Err(e);
        }
        if self.recognition.is_none() {
            self.start(language)?;
        }
        if let Some(r) = &mut self.recognition {
            r.finish();
            self.words.extend(r.flatten());
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn levels_follow_the_loudness() {
        assert_eq!(levels(&[0.1, 0.2, 0.4, 0.0], 2), [0.5, 1.0]);
        assert_eq!(levels(&[0.5], 2), [1.0, 1.0]);
        assert_eq!(levels(&[], 2), [0.0, 0.0]);
    }

    #[test]
    fn a_doubtful_language_is_the_usual_one() {
        let heard = |l: &str, p| Some((l.to_owned(), p));
        assert_eq!(chosen(heard("uk", 0.9), "ru"), "uk");
        assert_eq!(chosen(heard("uk", 0.3), "ru"), "ru");
        assert_eq!(chosen(heard("uk", 0.3), "de"), "uk");
        assert_eq!(chosen(None, "en"), "en");
        assert_eq!(chosen(None, "de"), "ru");
    }

    #[test]
    fn words_become_a_text() {
        let word = |text: &str, join| Word {
            text: text.to_owned(),
            start: 0.0,
            end: 0.0,
            join,
        };
        assert_eq!(
            joined(&[
                word("One", false),
                word("two", false),
                word("!", true),
                word("\n\n", false),
                word("Three", false)
            ]),
            "One two!\n\nThree"
        );
    }

    /// The wave and the length of a recorded message (AAC, 48 kHz).
    #[test]
    fn reads_a_voice_message() {
        let file = concat!(env!("CARGO_MANIFEST_DIR"), "/tests/files/voice.m4a");
        let w = wave(Path::new(file), 20).expect("wave");
        assert!((w.seconds - 2.0).abs() < 0.1, "{}", w.seconds);
        // Half a second each: quiet, loud, quiet, loud.
        let middle = [2, 7, 12, 17].map(|i| w.levels[i] > 0.5);
        assert_eq!(middle, [false, true, false, true], "{:?}", w.levels);
        assert!(wave(Path::new(env!("CARGO_MANIFEST_DIR")), 4).is_err());
    }
}
