//! Participants' drawings over the own screen (a thin layer over [`crate::overlay`]).

use flutter_rust_bridge::frb;

use crate::frb_generated::StreamSink;
use crate::overlay::{self, Layer, Patch};
pub use crate::overlay::{Pointer, PointerKind};

#[frb(mirror(PointerKind))]
pub enum _PointerKind {
    Down,
    Move,
    Up,
    Stop,
}

#[frb(mirror(Pointer), non_opaque)]
pub struct _Pointer {
    pub kind: PointerKind,
    pub x: f64,
    pub y: f64,
}

/// Whether this system can draw over the screen.
#[frb(sync)]
pub fn overlay_supported() -> bool {
    overlay::supported()
}

/// A change of the picture over the shared source.
#[frb(non_opaque)]
pub struct OverlayPart {
    /// Size of the whole picture, that is, of the source in pixels.
    pub canvas_width: u32,
    pub canvas_height: u32,
    /// The changed part.
    pub x: u32,
    pub y: u32,
    pub width: u32,
    pub height: u32,
    /// Its pixels, opacity premultiplied.
    pub rgba: Vec<u8>,
    /// Nothing is left on the whole picture.
    pub empty: bool,
}

impl From<OverlayPart> for Layer {
    fn from(p: OverlayPart) -> Self {
        Self {
            size: (p.canvas_width, p.canvas_height),
            patch: Patch {
                x: p.x,
                y: p.y,
                width: p.width,
                height: p.height,
                rgba: p.rgba,
            },
            empty: p.empty,
        }
    }
}

/// Change a part of the picture over the shared source.
#[frb(sync)]
pub fn overlay_show(source_id: String, window: bool, change: OverlayPart) -> bool {
    overlay::show(&source_id, window, change.into())
}

/// Whether the system keeps the drawings out of the stream.
#[frb(sync)]
pub fn overlay_excluded() -> bool {
    overlay::excluded()
}

/// Remove the drawings from the screen.
#[frb(sync)]
pub fn overlay_hide() {
    overlay::hide();
}

/// Draw with the mouse right on the shared screen: a stream of mouse events that always ends with
/// `Stop`.
pub fn overlay_pointer(source_id: String, window: bool, sink: StreamSink<Pointer>) {
    overlay::pointer_start(&source_id, window, move |p| {
        let _ = sink.add(p);
    });
}

#[frb(sync)]
pub fn overlay_pointer_stop() {
    overlay::pointer_stop();
}

/// Ctrl+Shift+D in any program (while sharing).
pub fn overlay_hotkey(sink: StreamSink<bool>) {
    overlay::hotkey_watch(move || {
        let _ = sink.add(true);
    });
}

#[frb(sync)]
pub fn overlay_hotkey_stop() {
    overlay::hotkey_unwatch();
}
