//! The YouTube player inside a window (a thin layer over [`crate::web`]).

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::frb_generated::StreamSink;
use crate::web::{self, ClipAsk, Page, Place};
pub use crate::web::{ClipEvent, ClipEventKind, ClipInfo};

/// Whether the system can show pages inside the app.
pub fn web_supported() -> bool {
    web::supported()
}

/// What a clip is called; `None`: there is no such clip.
pub async fn clip_info(id: String) -> Result<Option<ClipInfo>, CoreError> {
    web::clip_info(&id).await
}

#[frb(mirror(ClipEventKind))]
pub enum _ClipEventKind {
    Playing,
    Paused,
    Waiting,
    Ended,
    Refused,
    Escape,
    Wheel,
    Gone,
}

#[frb(mirror(ClipEvent))]
pub struct _ClipEvent {
    pub kind: ClipEventKind,
    pub at_ms: u32,
    pub of_ms: u32,
    pub wheel: i32,
}

#[frb(mirror(ClipInfo))]
pub struct _ClipInfo {
    pub title: String,
    pub author: String,
}

/// A player in the app window that is focused now.
#[frb(opaque)]
pub struct WebPage(Page);

impl WebPage {
    /// `referer` is the address on whose behalf clips are shown.
    #[frb(sync)]
    pub fn open(referer: String, data_dir: String) -> Option<WebPage> {
        Page::open(&referer, data_dir).map(WebPage)
    }

    pub fn events(&self, sink: StreamSink<ClipEvent>) {
        self.0.listen(move |e| {
            let _ = sink.add(e);
        });
    }

    /// Into the app window that is focused now.
    #[frb(sync)]
    pub fn come(&self) {
        self.0.come();
    }

    /// Get ready to play a clip.
    #[frb(sync)]
    pub fn cue(&self, id: String) {
        self.0.ask(&ClipAsk::Cue(id));
    }

    #[frb(sync)]
    pub fn play(&self, id: String) {
        self.0.ask(&ClipAsk::Play(id));
    }

    #[frb(sync)]
    pub fn resume(&self) {
        self.0.ask(&ClipAsk::Resume);
    }

    #[frb(sync)]
    pub fn pause(&self) {
        self.0.ask(&ClipAsk::Pause);
    }

    #[frb(sync)]
    pub fn seek(&self, seconds: f64) {
        self.0.ask(&ClipAsk::Seek(seconds));
    }

    /// 0…100.
    #[frb(sync)]
    pub fn volume(&self, volume: f64) {
        self.0.ask(&ClipAsk::Volume(volume));
    }

    #[frb(sync)]
    pub fn stop(&self) {
        self.0.ask(&ClipAsk::Stop);
    }

    /// Where to show: pixels from the corner of the window content; `clip_*` is the visible
    /// vertical part.
    #[frb(sync)]
    #[allow(clippy::too_many_arguments)]
    pub fn place(
        &self,
        left: i32,
        top: i32,
        width: i32,
        height: i32,
        clip_top: i32,
        clip_bottom: i32,
        visible: bool,
    ) {
        self.0.place(Place {
            left,
            top,
            width,
            height,
            clip_top,
            clip_bottom,
            visible,
        });
    }
}
