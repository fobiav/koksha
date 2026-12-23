//! A web page inside a window (a thin layer over [`crate::web`]).

use flutter_rust_bridge::frb;

use crate::web::{self, Page, Place};

/// Whether the system can show pages inside the app.
pub fn web_supported() -> bool {
    web::supported()
}

/// A page over the app window that is focused now.
#[frb(opaque)]
pub struct WebPage(Page);

impl WebPage {
    /// `referer` is the address on whose behalf the page is opened.
    #[frb(sync)]
    pub fn open(url: String, referer: String, data_dir: String) -> Option<WebPage> {
        Page::open(url, referer, data_dir).map(WebPage)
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

    /// Did not open.
    #[frb(sync)]
    pub fn failed(&self) -> bool {
        self.0.failed()
    }
}
