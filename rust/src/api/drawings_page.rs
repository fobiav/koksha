//! Drawings of viewers for other programs of this computer (a thin layer over [`crate::page`]).

use std::sync::{Mutex, MutexGuard};

use flutter_rust_bridge::frb;

use super::overlay::OverlayPart;
use crate::frb_generated::StreamSink;
use crate::page::Page;

static PAGE: Mutex<Option<Page>> = Mutex::new(None);
static WATCHED: Mutex<Option<StreamSink<u32>>> = Mutex::new(None);

fn page() -> MutexGuard<'static, Option<Page>> {
    PAGE.lock().unwrap_or_else(|e| e.into_inner())
}

/// Serve the page at `http://127.0.0.1:<port>/<key>`; 0 is any free port. Gives the port, `None` if
/// it is taken by another program.
#[frb(sync)]
pub fn drawings_page_open(port: u16, key: String) -> Option<u16> {
    let mut now = page();
    *now = None;
    let opened = Page::open(port, &key, |n| {
        let watched = WATCHED.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(sink) = watched.as_ref() {
            let _ = sink.add(u32::try_from(n).unwrap_or(u32::MAX));
        }
    });
    *now = opened.ok();
    now.as_ref().map(Page::port)
}

/// How many programs show the page now.
pub fn drawings_page_watched(sink: StreamSink<u32>) {
    *WATCHED.lock().unwrap_or_else(|e| e.into_inner()) = Some(sink);
}

/// A change of the picture; opacity is not premultiplied here.
#[frb(sync)]
pub fn drawings_page_show(change: OverlayPart) {
    if let Some(p) = page().as_ref() {
        p.show(&change.into());
    }
}

/// Nothing is shared any more.
#[frb(sync)]
pub fn drawings_page_clear() {
    if let Some(p) = page().as_ref() {
        p.clear();
    }
}

#[frb(sync)]
pub fn drawings_page_close() {
    *page() = None;
}
