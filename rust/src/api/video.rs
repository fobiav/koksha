//! Video inside the app: frames of a clip in order (a thin layer over [`crate::video`]). The
//! interface handles sound and time.

use flutter_rust_bridge::frb;

use crate::video::{self, Player};

/// Whether this system can show video inside the app.
#[frb(sync)]
pub fn video_supported() -> bool {
    video::supported()
}

/// What the video card can encode for shared screens; the processor compresses the rest. The first
/// call tries the encoders and may take a few seconds.
pub fn video_card_encoders() -> Vec<String> {
    crate::encoder::hardware()
}

/// What the video card can decode for streams of other people; connects it on the first call, which
/// takes up to a few seconds.
pub fn video_card_decoders() -> Vec<String> {
    crate::decoder::hardware()
}

/// Whether new streams are decoded on the video card.
#[frb(sync)]
pub fn set_video_card_decoding(allowed: bool) {
    crate::decoder::allow(allowed);
}

/// What decodes the last big stream, for the journal.
#[frb(sync)]
pub fn video_decoder_state() -> String {
    crate::decoder::state()
}

/// How this codec is compressed now, for the journal; empty: nothing to say.
#[frb(sync)]
pub fn video_encoder_state(codec: String) -> String {
    crate::encoder::state(&codec)
}

/// Writes the sound of a clip to its own file `to` (`.m4a`); `false` if there is none.
pub fn video_sound(path: String, to: String) -> bool {
    video::sound(&path, &to)
}

/// A picture (RGBA) → WebP for a sticker, within the server limit.
pub fn sticker_picture(width: u32, height: u32, rgba: Vec<u8>) -> Option<Vec<u8>> {
    video::picture_webp(width, height, rgba)
}

/// A sticker (WebM or WebP) prepared for showing at `size` pixels: WebP into the file `to`. `still`:
/// only its first frame, that is quick. `false` if it cannot be read.
pub fn sticker_view(path: String, size: u32, to: String, still: bool) -> bool {
    std::fs::read(path)
        .ok()
        .and_then(|file| video::sticker_view(&file, size, still))
        .is_some_and(|webp| std::fs::write(to, webp).is_ok())
}

/// A frame: BGRA, rows from top to bottom.
#[frb(non_opaque)]
pub struct VideoFrame {
    pub width: u32,
    pub height: u32,
    /// When to show it, ms from the start.
    pub ts: i64,
    pub bgra: Vec<u8>,
}

#[frb(opaque)]
pub struct VideoReader(Player);

impl VideoReader {
    /// Open a file; `None` if the system cannot read it.
    pub fn open(path: String, max_width: u32, max_height: u32) -> Option<VideoReader> {
        Player::open(&path, max_width, max_height).map(VideoReader)
    }

    #[frb(sync)]
    pub fn width(&self) -> u32 {
        self.0.info().width
    }

    #[frb(sync)]
    pub fn height(&self) -> u32 {
        self.0.info().height
    }

    #[frb(sync)]
    pub fn duration_ms(&self) -> i64 {
        self.0.info().duration_ms
    }

    /// The next frame not earlier than `from_ms`; `None` if the clip ended or was rewound.
    pub fn next(&self, from_ms: i64) -> Option<VideoFrame> {
        self.0.next(from_ms).map(|f| VideoFrame {
            width: f.width,
            height: f.height,
            ts: f.ts,
            bgra: f.bgra,
        })
    }

    pub fn seek(&self, ms: i64) {
        self.0.seek(ms);
    }
}

/// A small picture of the own shared screen.
pub struct ScreenPreview {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

/// Captures a whole screen on the video card, not larger than asked, and returns the id of the
/// track. An error, here or from [`screen_capture_ready`], says why the usual capture has to be used.
#[frb(sync)]
pub fn screen_capture_open(
    screen: i64,
    width: u32,
    height: u32,
    fps: u32,
    cursor: bool,
) -> Result<String, String> {
    crate::screen::open(crate::screen::Want {
        screen,
        width,
        height,
        fps,
        cursor,
    })
}

/// Waits for the first picture.
pub fn screen_capture_ready(id: String) -> Result<(), String> {
    crate::screen::ready(&id)
}

#[frb(sync)]
pub fn screen_capture_cursor(id: String, shown: bool) {
    crate::screen::show_cursor(&id, shown);
}

#[frb(sync)]
pub fn screen_capture_close(id: String) {
    crate::screen::close(&id);
}

/// The last picture since the previous question.
#[frb(sync)]
pub fn screen_capture_preview(id: String, width: u32) -> Option<ScreenPreview> {
    crate::screen::preview(&id, width).map(|p| ScreenPreview {
        width: p.width,
        height: p.height,
        rgba: p.rgba,
    })
}

/// What the capture on the video card does, for the journal; empty: it is not used.
#[frb(sync)]
pub fn screen_capture_state() -> String {
    crate::screen::state()
}

/// Takes the sound of the computer for a stream, always without this app, and returns the id of the
/// track. `window` is the id of the shared window, `None`: everything that plays.
#[frb(sync)]
pub fn screen_sound_open(window: Option<String>) -> Result<String, String> {
    crate::sound::open(window.as_deref())
}

#[frb(sync)]
pub fn screen_sound_close(id: String) {
    crate::sound::close(&id);
}

/// How the sound of the stream is taken, for the journal; empty: it is not.
#[frb(sync)]
pub fn screen_sound_state() -> String {
    crate::sound::state()
}
