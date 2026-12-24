//! Remote control: input of a call participant whom the sharer allowed to control, into the shared
//! screen or window.
//!
//! Coordinates come as fractions (0…1) of the shared source, keys as USB HID codes (like
//! `PhysicalKeyboardKey.usbHidUsage` in Flutter) and are turned into scan codes, so the two people
//! may have different layouts. Protection: input never reaches windows of this app; if the person
//! at the computer moves the mouse, the input goes silent for a second; when control ends, all
//! pressed buttons and keys are released. Windows only so far (`windows.rs`).

use std::collections::BTreeSet;
use std::sync::{Mutex, MutexGuard};

#[cfg(windows)]
mod stop_key;
#[cfg(windows)]
pub(crate) mod windows;

/// Mouse button.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Button {
    Left,
    Right,
    Middle,
}

/// What is shared: a screen by its WebRTC number or a window by HWND.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Target {
    Screen(i64),
    Window(isize),
}

impl Target {
    /// From the `id` of the source (flutter_webrtc: a window has its HWND as a number, a screen its
    /// number).
    pub fn parse(source_id: &str, window: bool) -> Option<Self> {
        if window {
            source_id
                .parse::<isize>()
                .ok()
                .filter(|h| *h != 0)
                .map(Target::Window)
        } else {
            Some(Target::Screen(source_id.parse().unwrap_or(-1)))
        }
    }
}

/// What the system cursor looks like now; what it means is the same on every system.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CursorShape {
    /// Hidden by the program under it, or outside the shared source.
    None,
    Arrow,
    Hand,
    Text,
    Wait,
    Progress,
    Cross,
    Move,
    LeftRight,
    UpDown,
    /// From the upper left corner to the lower right one.
    Diagonal,
    /// From the upper right corner to the lower left one.
    AntiDiagonal,
    Forbidden,
    Help,
}

/// The cursor over the shared source.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Cursor {
    /// Fractions of the source.
    pub x: f64,
    pub y: f64,
    pub shape: CursorShape,
    /// The person at the computer is moving it, not the controller.
    pub own: bool,
}

#[derive(Default)]
struct State {
    target: Option<Target>,
    buttons: BTreeSet<Button>,
    keys: BTreeSet<u16>,
    #[cfg(windows)]
    injector: windows::Injector,
}

static STATE: Mutex<Option<State>> = Mutex::new(None);

fn state() -> MutexGuard<'static, Option<State>> {
    STATE.lock().unwrap_or_else(|e| e.into_inner())
}

/// Whether this system can accept someone's input.
pub fn supported() -> bool {
    cfg!(windows)
}

/// Start accepting input for the shared source. Returns its size in pixels (the controller needs
/// the proportions), `None` if there is no source.
pub fn begin(source_id: &str, window: bool) -> Option<(u32, u32)> {
    let target = Target::parse(source_id, window)?;
    let size = size_of_target(&target)?;
    end();
    *state() = Some(State {
        target: Some(target),
        ..State::default()
    });
    #[cfg(windows)]
    stop_key::watch(true);
    Some(size)
}

/// Size of a screen or window in pixels without starting control.
pub fn source_size(source_id: &str, window: bool) -> Option<(u32, u32)> {
    size_of_target(&Target::parse(source_id, window)?)
}

#[cfg(windows)]
fn size_of_target(target: &Target) -> Option<(u32, u32)> {
    let r = windows::rect(target)?;
    Some((
        (r.right - r.left).max(1) as u32,
        (r.bottom - r.top).max(1) as u32,
    ))
}

#[cfg(not(windows))]
fn size_of_target(_target: &Target) -> Option<(u32, u32)> {
    None
}

/// Finish: release everything pressed and accept nothing more.
pub fn end() {
    #[cfg(windows)]
    stop_key::watch(false);
    let Some(mut s) = state().take() else { return };
    #[cfg(windows)]
    {
        for b in std::mem::take(&mut s.buttons) {
            s.injector.button(b, false);
        }
        for k in std::mem::take(&mut s.keys) {
            s.injector.key(k, false);
        }
    }
    #[cfg(not(windows))]
    {
        s.buttons.clear();
        s.keys.clear();
    }
}

/// The owner pressed Esc twice (or Ctrl+Alt+Esc): time to take control back.
pub fn stop_pressed() -> bool {
    #[cfg(windows)]
    {
        stop_key::take()
    }
    #[cfg(not(windows))]
    {
        false
    }
}

/// Where the cursor is and what it looks like; `None` when nobody controls or the source is gone.
pub fn cursor() -> Option<Cursor> {
    let mut guard = state();
    let s = guard.as_mut()?;
    #[cfg(windows)]
    return s.injector.look(&s.target?);
    #[cfg(not(windows))]
    {
        let _ = s;
        None
    }
}

/// Cursor to a point (fractions of the source).
pub fn move_to(x: f64, y: f64) {
    let mut guard = state();
    let Some(s) = guard.as_mut() else { return };
    #[cfg(windows)]
    if let Some(t) = s.target {
        s.injector.move_to(&t, x, y);
    }
    #[cfg(not(windows))]
    let _ = (s.target.as_ref(), x, y);
}

pub fn button(button: Button, down: bool) {
    let mut guard = state();
    let Some(s) = guard.as_mut() else { return };
    // Only what was pressed through us is released.
    let known = down && s.buttons.insert(button) || !down && s.buttons.remove(&button);
    #[cfg(windows)]
    if known {
        s.injector.button(button, down);
    }
    #[cfg(not(windows))]
    let _ = known;
}

/// Wheel: clicks, up is positive.
pub fn wheel(notches: i32) {
    let mut guard = state();
    let Some(s) = guard.as_mut() else { return };
    #[cfg(windows)]
    s.injector.wheel(notches);
    #[cfg(not(windows))]
    let _ = (s, notches);
}

/// A key by its USB HID code.
pub fn key(hid: u32, down: bool) {
    let Some(scan) = scan_code(hid) else { return };
    let mut guard = state();
    let Some(s) = guard.as_mut() else { return };
    // Repeated presses while holding pass through; only what was pressed through us is released.
    let known = if down {
        s.keys.insert(scan);
        true
    } else {
        s.keys.remove(&scan)
    };
    #[cfg(windows)]
    if known {
        s.injector.key(scan, down);
    }
    #[cfg(not(windows))]
    let _ = known;
}

/// Which keys (USB HID codes) are held now, in any program. Nothing is intercepted.
pub fn keys_down(hids: &[u32]) -> Vec<bool> {
    hids.iter()
        .map(|hid| scan_code(*hid).is_some_and(key_down))
        .collect()
}

#[cfg(windows)]
fn key_down(scan: u16) -> bool {
    windows::key_down(scan)
}

#[cfg(not(windows))]
fn key_down(_scan: u16) -> bool {
    false
}

/// USB HID code (page 7, keyboard) → set 1 scan code; high byte `0xE0` marks an extended key.
pub fn scan_code(hid: u32) -> Option<u16> {
    if hid >> 16 != 0x07 {
        return None;
    }
    const LETTERS: [u16; 26] = [
        0x1E, 0x30, 0x2E, 0x20, 0x12, 0x21, 0x22, 0x23, 0x17, 0x24, 0x25, 0x26, 0x32, 0x31, 0x18,
        0x19, 0x10, 0x13, 0x1F, 0x14, 0x16, 0x2F, 0x11, 0x2D, 0x15, 0x2C,
    ];
    const KEYPAD_DIGITS: [u16; 9] = [0x4F, 0x50, 0x51, 0x4B, 0x4C, 0x4D, 0x47, 0x48, 0x49];
    let u = (hid & 0xFFFF) as u16;
    Some(match u {
        0x04..=0x1D => LETTERS[usize::from(u - 0x04)],
        0x1E..=0x27 => u - 0x1E + 0x02, // 1…9, 0
        0x28 => 0x1C,                   // Enter
        0x29 => 0x01,                   // Esc
        0x2A => 0x0E,                   // Backspace
        0x2B => 0x0F,                   // Tab
        0x2C => 0x39,                   // space
        0x2D => 0x0C,
        0x2E => 0x0D,
        0x2F => 0x1A,
        0x30 => 0x1B,
        0x31 => 0x2B,
        0x33 => 0x27,
        0x34 => 0x28,
        0x35 => 0x29,
        0x36 => 0x33,
        0x37 => 0x34,
        0x38 => 0x35,
        0x39 => 0x3A,                   // Caps Lock
        0x3A..=0x43 => u - 0x3A + 0x3B, // F1…F10
        0x44 => 0x57,
        0x45 => 0x58,
        0x46 => 0xE037, // Print Screen
        0x47 => 0x46,   // Scroll Lock
        0x49 => 0xE052, // Insert
        0x4A => 0xE047, // Home
        0x4B => 0xE049, // Page Up
        0x4C => 0xE053, // Delete
        0x4D => 0xE04F, // End
        0x4E => 0xE051, // Page Down
        0x4F => 0xE04D, // →
        0x50 => 0xE04B, // ←
        0x51 => 0xE050, // ↓
        0x52 => 0xE048, // ↑
        0x53 => 0x45,   // Num Lock
        0x54 => 0xE035,
        0x55 => 0x37,
        0x56 => 0x4A,
        0x57 => 0x4E,
        0x58 => 0xE01C, // numpad Enter
        0x59..=0x61 => KEYPAD_DIGITS[usize::from(u - 0x59)],
        0x62 => 0x52,
        0x63 => 0x53,
        0x64 => 0x56,
        0x65 => 0xE05D, // menu
        0xE0 => 0x1D,   // left Ctrl
        0xE1 => 0x2A,   // left Shift
        0xE2 => 0x38,   // left Alt
        0xE3 => 0xE05B, // left Win
        0xE4 => 0xE01D, // right Ctrl
        0xE5 => 0x36,   // right Shift
        0xE6 => 0xE038, // right Alt
        0xE7 => 0xE05C, // right Win
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hid_to_scan_codes() {
        assert_eq!(scan_code(0x0007_0004), Some(0x1E)); // A
        assert_eq!(scan_code(0x0007_001D), Some(0x2C)); // Z
        assert_eq!(scan_code(0x0007_0027), Some(0x0B)); // 0
        assert_eq!(scan_code(0x0007_0045), Some(0x58)); // F12
        assert_eq!(scan_code(0x0007_0052), Some(0xE048)); // ↑
        assert_eq!(scan_code(0x0007_0062), Some(0x52)); // numpad 0
        assert_eq!(scan_code(0x0007_00E6), Some(0xE038)); // right Alt
        assert_eq!(scan_code(0x000C_00E9), None); // media keys are not the keyboard
    }

    #[test]
    fn targets_from_source_ids() {
        assert_eq!(Target::parse("131234", true), Some(Target::Window(131234)));
        assert_eq!(Target::parse("0", true), None);
        assert_eq!(Target::parse("1", false), Some(Target::Screen(1)));
        assert_eq!(Target::parse("screen:0:0", false), Some(Target::Screen(-1)));
    }

    #[test]
    fn no_input_without_begin() {
        end();
        key(0x0007_0004, true);
        button(Button::Left, true);
        assert!(state().is_none());
    }
}
