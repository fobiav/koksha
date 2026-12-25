//! Starting the core.

use flutter_rust_bridge::frb;

/// Called by the bridge once at app startup.
#[frb(init)]
pub fn init_app() {
    crate::crash::watch();
    flutter_rust_bridge::setup_default_user_utils();
    crate::trials::set();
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

/// The system draws the shadow of a window without a system frame (Windows). `window`: its HWND.
#[frb(sync)]
pub fn system_window_shadow(window: i64) {
    crate::protect::system_shadow(window);
}
