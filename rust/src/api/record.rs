//! Recording a call to a file (a thin layer over [`crate::record`]).

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::record::{self, Kind};

/// Where the sound of the recorded stream comes from.
pub enum RecordSoundKind {
    None,
    /// Sound track of someone's stream (track `id`).
    Track,
    /// The own shared screen: everything playing except this app.
    System,
    /// The own shared window: only its program (`id` of the source).
    Window,
}

/// Whether this system can record.
#[frb(sync)]
pub fn record_supported() -> bool {
    record::supported()
}

/// Start recording a conversation (sound only) to `path` (`.m4a`).
pub fn record_call_start(path: String, mic_on: bool) -> Result<(), CoreError> {
    record::start_call(&path, mic_on)
}

/// Start recording a stream to `path` (`.mp4`); `video` is the `id` of the video track. The track
/// is looked up on the interface thread, so the call is not in the background.
#[frb(sync)]
pub fn record_stream_start(
    path: String,
    video: String,
    sound: RecordSoundKind,
    sound_id: String,
    mic_on: bool,
) -> Result<(), CoreError> {
    let sound = match sound {
        RecordSoundKind::None => record::StreamSound::None,
        RecordSoundKind::Track => record::StreamSound::Track(sound_id),
        RecordSoundKind::System => record::StreamSound::System,
        RecordSoundKind::Window => record::StreamSound::Window(sound_id),
    };
    record::start_stream(&path, &video, sound, mic_on)
}

/// Start recording a video message (`.mp4`): the camera (`id` of its track) cut to a square, and a
/// microphone (empty: the usual one). Not in the background, as above.
#[frb(sync)]
pub fn record_message_start(
    path: String,
    video: String,
    microphone: String,
) -> Result<(), CoreError> {
    record::start_message(&path, &video, &microphone)
}

pub fn record_message_stop() -> Result<bool, CoreError> {
    record::stop(Kind::Message)
}

/// Whether to record the own microphone.
#[frb(sync)]
pub fn record_set_mic(enabled: bool) {
    record::set_mic(enabled);
}

/// Whose voices are in the recording of a stream (`id` of their sound tracks): only of those who
/// agreed.
#[frb(sync)]
pub fn record_stream_voices(ids: Vec<String>) {
    record::set_voices(&ids);
}

/// Stop recording; `false` if there was none.
pub fn record_call_stop() -> Result<bool, CoreError> {
    record::stop(Kind::Call)
}

pub fn record_stream_stop() -> Result<bool, CoreError> {
    record::stop(Kind::Stream)
}
