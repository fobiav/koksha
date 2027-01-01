//! Voice messages: the wave and the text (a thin layer over [`crate::speech`]).

use std::path::PathBuf;

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::frb_generated::StreamSink;
use crate::speech::{self, model};

/// How loud a message is from its beginning to its end (0…1) and how long it is.
pub struct VoiceWave {
    pub levels: Vec<f64>,
    pub millis: u32,
}

/// Progress of the download of the speech model. The last event has `ready` or `error`.
pub struct SpeechDownload {
    /// Bytes of [`speech_size`].
    pub done: u32,
    pub ready: bool,
    pub error: Option<CoreError>,
}

async fn work<T: Send + 'static>(
    f: impl FnOnce() -> Result<T, CoreError> + Send + 'static,
) -> Result<T, CoreError> {
    tokio::task::spawn_blocking(f)
        .await
        .map_err(|e| CoreError::new(crate::error::CoreErrorKind::Io, e.to_string()))?
}

/// The wave of a sound file in `bars` levels.
pub async fn voice_wave(path: String, bars: u32) -> Result<VoiceWave, CoreError> {
    work(move || {
        let w = speech::wave(path.as_ref(), bars as usize)?;
        #[allow(clippy::cast_possible_truncation, clippy::cast_sign_loss)]
        Ok(VoiceWave {
            levels: w.levels.into_iter().map(f64::from).collect(),
            millis: (w.seconds * 1000.0) as u32,
        })
    })
    .await
}

/// What is said in a sound file, empty if there is no speech. `dir` holds the model; `language` is
/// the usual one of the person.
pub async fn speech_text(path: String, dir: String, language: String) -> Result<String, CoreError> {
    work(move || speech::text(path.as_ref(), dir.as_ref(), &language)).await
}

/// The size of the speech model when it is downloaded.
#[frb(sync)]
pub fn speech_size() -> u32 {
    u32::try_from(model::size()).unwrap_or(u32::MAX)
}

#[frb(sync)]
pub fn speech_ready(dir: String) -> bool {
    model::ready(dir.as_ref())
}

/// Downloads the speech model into `dir` (a folder only for it).
pub async fn speech_download(dir: String, sink: StreamSink<SpeechDownload>) {
    let event = |done: u64| SpeechDownload {
        done: u32::try_from(done).unwrap_or(u32::MAX),
        ready: false,
        error: None,
    };
    let percent = std::sync::atomic::AtomicU64::new(u64::MAX);
    let result = model::fetch(&PathBuf::from(dir), |done| {
        let now = done * 100 / model::size();
        if percent.swap(now, std::sync::atomic::Ordering::Relaxed) != now {
            let _ = sink.add(event(done));
        }
    })
    .await;
    let _ = sink.add(SpeechDownload {
        ready: result.is_ok(),
        error: result.err(),
        ..event(0)
    });
}

pub async fn speech_remove(dir: String) -> Result<(), CoreError> {
    work(move || model::remove(dir.as_ref())).await
}
