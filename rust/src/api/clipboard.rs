//! Pictures and files in the clipboard (a thin layer over [`crate::clipboard`]).

use flutter_rust_bridge::frb;

use crate::clipboard::{self, Picture};

/// A picture: RGBA not multiplied by opacity, rows from top to bottom.
#[frb(non_opaque)]
pub struct ClipboardImage {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

/// A picture from the clipboard.
pub fn clipboard_image() -> Option<ClipboardImage> {
    clipboard::image().map(|p| ClipboardImage {
        width: p.width,
        height: p.height,
        rgba: p.rgba,
    })
}

/// Paths of copied files (folders are skipped).
pub fn clipboard_files() -> Vec<String> {
    clipboard::files()
}

/// Copy a picture.
pub fn clipboard_set_image(image: ClipboardImage) -> bool {
    clipboard::set_image(Picture {
        width: image.width,
        height: image.height,
        rgba: image.rgba,
    })
}
