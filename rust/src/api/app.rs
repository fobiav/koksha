//! Starting the core.

use flutter_rust_bridge::frb;

use crate::frb_generated::StreamSink;

/// Called by the bridge once at app startup.
#[frb(init)]
pub fn init_app() {
    crate::crash::watch();
    flutter_rust_bridge::setup_default_user_utils();
    crate::trials::set();
}

/// A line of the core for the journal: the part of the app and what has happened.
pub struct JournalLine {
    pub topic: String,
    pub text: String,
}

/// Everything the core has to say to the journal, from the start of the app.
pub fn journal_lines(sink: StreamSink<JournalLine>) {
    crate::journal::listen(move |line| {
        let _ = sink.add(JournalLine {
            topic: line.topic.to_owned(),
            text: line.text,
        });
    });
}

/// How much memory the app takes and how much is left, for the journal; empty: unknown here.
#[frb(sync)]
pub fn memory_state() -> String {
    crate::crash::memory()
}

/// During a call Windows must not slow the app down when its window is not in front: the streams
/// it watches would lose speed and quality. `false` if the system did not take it.
#[frb(sync)]
pub fn set_in_call(enabled: bool) -> bool {
    crate::power::set_in_call(enabled)
}

/// The screen does not turn off by itself. `false` if the system did not take it (not Windows).
#[frb(sync)]
pub fn keep_screen_on(enabled: bool) -> bool {
    crate::power::keep_screen_on(enabled)
}

/// How long nobody has touched the mouse or the keyboard, in any program, ms. `None`: unknown here
/// (not Windows).
#[frb(sync)]
pub fn untouched_ms() -> Option<u32> {
    crate::power::untouched_ms()
}

/// Protect the app windows from screenshots and screen recording (while a secret chat is open).
/// `false` if the system cannot do it (not Windows).
#[frb(sync)]
pub fn set_capture_protection(on: bool) -> bool {
    crate::protect::set_capture_protection(on)
}

/// The icon of the windows of the app on the taskbar (Windows): two PNGs, `None` for the usual one.
#[frb(sync)]
pub fn set_window_icon(large: Option<Vec<u8>>, small: Option<Vec<u8>>) {
    crate::protect::set_window_icon(large.as_deref(), small.as_deref());
}

/// Flash the app button on the taskbar (Windows) until the window is looked at.
#[frb(sync)]
pub fn flash_window() {
    crate::protect::flash_window();
}

/// The mouse is over the "maximise" button drawn by the app (Windows).
#[frb(sync)]
pub fn mouse_over_maximize_button() -> bool {
    crate::protect::over_maximize_button()
}

/// Prepares a window for a title bar drawn by the app (Windows). `window`: its HWND. `whole`: it has
/// no title bar at all.
#[frb(sync)]
pub fn own_window_frame(window: i64, whole: bool) {
    crate::frame::own(window, whole);
}

/// Only what is drawn in the window is seen, everything else is what lies behind it.
#[frb(sync)]
pub fn clear_window(window: i64) {
    crate::frame::clear(window);
}

/// Keeps a window off the screen while it has no picture: just opened or about to be closed.
#[frb(sync)]
pub fn cloak_window(window: i64) {
    crate::frame::cloak(window);
}

/// Puts a window with a picture on the screen. `background`: `0xRRGGBB`, seen until the system has
/// the picture.
#[frb(sync)]
pub fn reveal_window(window: i64, background: u32) {
    crate::frame::reveal(window, background);
}

/// A part of the title bar by which the system moves the window, in pixels of the content: left,
/// top, right, bottom; `None` when it is gone. `key` tells the parts of one window apart.
#[frb(sync)]
pub fn window_title_area(window: i64, key: i64, area: Option<Vec<i32>>) {
    let area = area.and_then(|a| match a[..] {
        [left, top, right, bottom] => Some(crate::frame::Area {
            left,
            top,
            right,
            bottom,
        }),
        _ => None,
    });
    crate::frame::title(window, key, area);
}

/// The speaker the system plays to unless told otherwise; `None`: unknown here (not Windows).
pub fn default_speaker() -> Option<String> {
    crate::sound::default_speaker()
}
