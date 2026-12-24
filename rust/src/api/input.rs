//! Remote control: the controller's input into the shared screen or window (a thin layer over
//! [`crate::input`]).

use flutter_rust_bridge::frb;

use crate::input::{self, Button};

/// Size of the shared source in pixels.
#[frb(non_opaque)]
pub struct InputArea {
    pub width: u32,
    pub height: u32,
}

/// Whether this system can accept someone's input.
#[frb(sync)]
pub fn input_supported() -> bool {
    input::supported()
}

/// Start accepting input for the shared source (`id` from the sharing list).
#[frb(sync)]
pub fn input_begin(source_id: String, window: bool) -> Option<InputArea> {
    input::begin(&source_id, window).map(|(width, height)| InputArea { width, height })
}

/// Size of a screen or window from the sharing list in pixels.
#[frb(sync)]
pub fn source_size(source_id: String, window: bool) -> Option<InputArea> {
    input::source_size(&source_id, window).map(|(width, height)| InputArea { width, height })
}

/// The encoder treats this video track as a screen, not as a camera (Windows); `false` if it could
/// not be told.
#[frb(sync)]
pub fn mark_as_screen(track_id: String) -> bool {
    #[cfg(windows)]
    return crate::plugin::mark_as_screen(&track_id);
    #[cfg(not(windows))]
    {
        let _ = track_id;
        false
    }
}

/// End control and release everything pressed.
#[frb(sync)]
pub fn input_end() {
    input::end();
}

/// Whether the emergency stop (Esc twice) was pressed since the last question.
#[frb(sync)]
pub fn input_stop_pressed() -> bool {
    input::stop_pressed()
}

/// Cursor to a point: fractions 0…1 of the source.
#[frb(sync)]
pub fn input_move(x: f64, y: f64) {
    input::move_to(x, y);
}

/// Mouse button: 0 left, 1 right, 2 middle.
#[frb(sync)]
pub fn input_button(button: u8, down: bool) {
    let b = match button {
        1 => Button::Right,
        2 => Button::Middle,
        _ => Button::Left,
    };
    input::button(b, down);
}

/// Wheel: clicks, up is positive.
#[frb(sync)]
pub fn input_wheel(notches: i32) {
    input::wheel(notches);
}

/// A key by its USB HID code.
#[frb(sync)]
pub fn input_key(hid: u32, down: bool) {
    input::key(hid, down);
}

/// Which keys (USB HID codes) are held now, in any program: hotkeys above other programs.
#[frb(sync)]
pub fn keys_down(hids: Vec<u32>) -> Vec<bool> {
    input::keys_down(&hids)
}
