//! Call recording: a conversation is sound in M4A, a shared screen (someone's or the own one) is
//! video with sound in MP4. Windows only so far (`windows.rs`); on other systems `supported()` is
//! `false` and the interface does not offer recording.
//!
//! A conversation and a stream can be recorded at the same time, one of each. Who may be recorded
//! (the `no_rec` ban, consent of group members) is decided by the interface before the call.

use std::sync::{Mutex, MutexGuard};

use crate::error::{CoreError, CoreErrorKind, CoreResult};

mod mix;
#[cfg(windows)]
mod windows;

#[cfg(windows)]
use windows::Recorder;

#[cfg(not(windows))]
struct Recorder;

#[cfg(not(windows))]
impl Recorder {
    fn call(_path: &str, _mic_on: bool) -> Result<Self, String> {
        Err("recording is not supported on this system yet".into())
    }
    fn stream(_path: &str, _video: &str, _sound: StreamSound) -> Result<Self, String> {
        Err("recording is not supported on this system yet".into())
    }
    fn set_mic(&self, _on: bool) {}
    fn stop(self) -> Result<(), String> {
        Ok(())
    }
}

/// Where the sound of the recorded stream comes from.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum StreamSound {
    None,
    /// Sound track of someone's stream.
    Track(String),
    /// The own shared screen: everything playing except this app.
    System,
    /// The own shared window: only its program (`id` of the source).
    Window(String),
}

/// What is being recorded.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Kind {
    Call,
    Stream,
}

type Slot = Mutex<Option<Recorder>>;

static CALL: Slot = Mutex::new(None);
static STREAM: Slot = Mutex::new(None);

fn slot(kind: Kind) -> MutexGuard<'static, Option<Recorder>> {
    match kind {
        Kind::Call => &CALL,
        Kind::Stream => &STREAM,
    }
    .lock()
    .unwrap_or_else(|e| e.into_inner())
}

fn err(message: String) -> CoreError {
    CoreError::new(CoreErrorKind::Record, message)
}

/// Whether this system can record.
pub fn supported() -> bool {
    cfg!(windows)
}

fn start(kind: Kind, create: impl FnOnce() -> Result<Recorder, String>) -> CoreResult<()> {
    let mut slot = slot(kind);
    if slot.is_some() {
        return Err(err("recording is already running".into()));
    }
    *slot = Some(create().map_err(err)?);
    Ok(())
}

/// Start recording a conversation to `path` (`.m4a`).
pub fn start_call(path: &str, mic_on: bool) -> CoreResult<()> {
    start(Kind::Call, || Recorder::call(path, mic_on))
}

/// Start recording a stream to `path` (`.mp4`); `video` is the `id` of the video track. Call from
/// the interface thread.
pub fn start_stream(path: &str, video: &str, sound: StreamSound) -> CoreResult<()> {
    start(Kind::Stream, || Recorder::stream(path, video, sound))
}

/// Whether to record the own microphone (if it is off in the call, it is not in the recording).
pub fn set_mic(on: bool) {
    if let Some(r) = slot(Kind::Call).as_ref() {
        r.set_mic(on);
    }
}

/// Stop recording and finish the file. `false` if there was no recording.
pub fn stop(kind: Kind) -> CoreResult<bool> {
    let Some(r) = slot(kind).take() else {
        return Ok(false);
    };
    r.stop().map_err(err)?;
    Ok(true)
}
