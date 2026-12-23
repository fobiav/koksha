//! A web page inside the app window (YouTube clips): a WebView2 window that lies over a place in
//! the interface and moves with it. Windows only; on other systems the link opens in the browser.

/// A place in the app window, screen pixels from the top left corner of its content. `clip` is the
/// visible part (the rest is scrolled away).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Place {
    pub left: i32,
    pub top: i32,
    pub width: i32,
    pub height: i32,
    pub clip_top: i32,
    pub clip_bottom: i32,
    pub visible: bool,
}

#[cfg(windows)]
#[path = "windows.rs"]
mod imp;

#[cfg(not(windows))]
mod imp {
    use super::Place;

    pub fn supported() -> bool {
        false
    }

    pub struct Page;

    impl Page {
        pub fn open(_url: String, _referer: String, _data_dir: String) -> Option<Page> {
            None
        }

        pub fn place(&self, _place: Place) {}

        pub fn failed(&self) -> bool {
            true
        }
    }
}

pub use imp::{Page, supported};
