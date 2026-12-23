//! Participants' drawings over the own screen (a thin layer over [`crate::overlay`]).

use flutter_rust_bridge::frb;

use crate::frb_generated::StreamSink;
use crate::overlay::{self, Patch};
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

/// Show a picture over the shared source. `x`, `y` are offsets from its top left corner in pixels,
/// `rgba` has premultiplied opacity.
#[frb(sync)]
pub fn overlay_show(
    source_id: String,
    window: bool,
    x: i32,
    y: i32,
    width: u32,
    height: u32,
    rgba: Vec<u8>,
) -> bool {
    overlay::show(
        &source_id,
        window,
        Patch {
            x,
            y,
            width,
            height,
            rgba,
        },
    )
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
