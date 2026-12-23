//! Drawings of call participants over the own screen or window being shared: a transparent window
//! that mouse and keyboard pass through. It does not get into the stream itself (viewers have their
//! own drawings over the picture). The interface draws with the same code as the canvas in the app;
//! the core holds the finished picture over the right place (Windows only so far).

#[cfg(windows)]
mod pointer;
#[cfg(windows)]
mod windows;

#[cfg(windows)]
use crate::input::Target;

/// A piece of the picture over the shared source.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Patch {
    /// Offset from the top left corner of the source, pixels.
    pub x: i32,
    pub y: i32,
    pub width: u32,
    pub height: u32,
    /// Rows from top to bottom, opacity already multiplied.
    pub rgba: Vec<u8>,
}

impl Patch {
    /// The sizes match the data.
    pub fn is_valid(&self) -> bool {
        self.width > 0
            && self.height > 0
            && self.rgba.len() == self.width as usize * self.height as usize * 4
    }
}

/// What the mouse does while drawing on the own screen.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PointerKind {
    Down,
    Move,
    Up,
    /// Esc, the right button or the end of sharing.
    Stop,
}

/// The mouse over the shared source; `x`, `y` are fractions 0…1.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Pointer {
    pub kind: PointerKind,
    pub x: f64,
    pub y: f64,
}

/// Draw with the mouse right on the shared screen or window.
pub fn pointer_start(
    source_id: &str,
    window: bool,
    sink: impl Fn(Pointer) + Send + 'static,
) -> bool {
    #[cfg(windows)]
    {
        Target::parse(source_id, window).is_some_and(|t| pointer::start(t, sink))
    }
    #[cfg(not(windows))]
    {
        let _ = (source_id, window, sink);
        false
    }
}

pub fn pointer_stop() {
    #[cfg(windows)]
    pointer::stop();
}

/// Report Ctrl+Shift+D in any program.
pub fn hotkey_watch(sink: impl Fn() + Send + 'static) {
    #[cfg(windows)]
    pointer::watch_hotkey(sink);
    #[cfg(not(windows))]
    let _ = sink;
}

pub fn hotkey_unwatch() {
    #[cfg(windows)]
    pointer::unwatch_hotkey();
}

/// Whether this system can draw over the screen.
pub fn supported() -> bool {
    cfg!(windows)
}

/// Show a picture over the shared source (`id` as in remote control). `false` if it failed.
#[cfg(windows)]
pub fn show(source_id: &str, window: bool, patch: Patch) -> bool {
    match Target::parse(source_id, window) {
        Some(target) if patch.is_valid() => windows::show(target, patch),
        _ => false,
    }
}

#[cfg(not(windows))]
pub fn show(_source_id: &str, _window: bool, _patch: Patch) -> bool {
    false
}

/// Remove the drawings from the screen.
pub fn hide() {
    #[cfg(windows)]
    windows::hide();
}

#[cfg(test)]
mod tests {
    use super::Patch;

    #[test]
    fn patch_size_must_match_pixels() {
        let p = Patch {
            x: 0,
            y: 0,
            width: 2,
            height: 1,
            rgba: vec![0; 8],
        };
        assert!(p.is_valid());
        assert!(!Patch { height: 2, ..p }.is_valid());
    }
}
