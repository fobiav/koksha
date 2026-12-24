//! Starting the core.

use flutter_rust_bridge::frb;

/// Called by the bridge once at app startup.
#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

/// Protect the app windows from screenshots and screen recording (while a secret chat is open).
/// `false` if the system cannot do it (not Windows).
#[frb(sync)]
pub fn set_capture_protection(on: bool) -> bool {
    crate::protect::set_capture_protection(on)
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
