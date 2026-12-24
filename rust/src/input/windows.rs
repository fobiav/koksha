//! Input on Windows: the cursor by `SetCursorPos`; buttons, wheel and keys by `SendInput` (keys by
//! scan codes, the layout does not matter).

use std::mem::size_of;
use std::time::{Duration, Instant};

use windows::Win32::Foundation::{HWND, POINT, RECT};
use windows::Win32::Graphics::Dwm::{DWMWA_EXTENDED_FRAME_BOUNDS, DwmGetWindowAttribute};
use windows::Win32::Graphics::Gdi::{
    DEVMODEW, DISPLAY_DEVICEW, ENUM_CURRENT_SETTINGS, EnumDisplayDevicesW, EnumDisplaySettingsW,
};
use windows::Win32::UI::Input::KeyboardAndMouse::{
    GetAsyncKeyState, INPUT, INPUT_0, INPUT_KEYBOARD, INPUT_MOUSE, KEYBD_EVENT_FLAGS, KEYBDINPUT,
    KEYEVENTF_EXTENDEDKEY, KEYEVENTF_KEYUP, KEYEVENTF_SCANCODE, MAPVK_VSC_TO_VK_EX,
    MOUSE_EVENT_FLAGS, MOUSEEVENTF_LEFTDOWN, MOUSEEVENTF_LEFTUP, MOUSEEVENTF_MIDDLEDOWN,
    MOUSEEVENTF_MIDDLEUP, MOUSEEVENTF_RIGHTDOWN, MOUSEEVENTF_RIGHTUP, MOUSEEVENTF_WHEEL,
    MOUSEINPUT, MapVirtualKeyW, SendInput, VIRTUAL_KEY,
};
use windows::Win32::UI::WindowsAndMessaging::{
    GA_ROOT, GetAncestor, GetCursorPos, GetSystemMetrics, GetWindowRect, GetWindowThreadProcessId,
    IsWindow, SM_CXVIRTUALSCREEN, SM_CYVIRTUALSCREEN, SM_XVIRTUALSCREEN, SM_YVIRTUALSCREEN,
    SetCursorPos, WindowFromPoint,
};
use windows::core::PCWSTR;

use super::{Button, Target};

/// The real mouse moved: foreign input is silent for this long.
const OVERRIDE: Duration = Duration::from_secs(1);

#[derive(Default)]
pub struct Injector {
    last: Option<(i32, i32)>,
    paused_until: Option<Instant>,
}

/// Rectangle of the target on the desktop (pixels).
pub fn rect(target: &Target) -> Option<RECT> {
    match target {
        Target::Window(hwnd) => {
            let hwnd = HWND(*hwnd as *mut _);
            // SAFETY: we check that the window is still alive; RECT is an ordinary structure.
            unsafe {
                if !IsWindow(Some(hwnd)).as_bool() {
                    return None;
                }
                let mut r = RECT::default();
                let dwm = DwmGetWindowAttribute(
                    hwnd,
                    DWMWA_EXTENDED_FRAME_BOUNDS,
                    (&raw mut r).cast(),
                    size_of::<RECT>() as u32,
                );
                if dwm.is_err() && GetWindowRect(hwnd, &mut r).is_err() {
                    return None;
                }
                Some(r)
            }
        }
        Target::Screen(index) => screen_rect(*index),
    }
}

/// A screen by its number as WebRTC counts it (order of `EnumDisplayDevices`); an unknown number
/// means the whole desktop.
fn screen_rect(index: i64) -> Option<RECT> {
    if index >= 0 {
        let mut device = DISPLAY_DEVICEW {
            cb: size_of::<DISPLAY_DEVICEW>() as u32,
            ..Default::default()
        };
        // SAFETY: structures with their size filled in, the device name comes from the system's
        // answer.
        unsafe {
            if EnumDisplayDevicesW(PCWSTR::null(), index as u32, &mut device, 0).as_bool() {
                let mut mode = DEVMODEW {
                    dmSize: size_of::<DEVMODEW>() as u16,
                    ..Default::default()
                };
                if EnumDisplaySettingsW(
                    PCWSTR(device.DeviceName.as_ptr()),
                    ENUM_CURRENT_SETTINGS,
                    &mut mode,
                )
                .as_bool()
                {
                    let pos = mode.Anonymous1.Anonymous2.dmPosition;
                    return Some(RECT {
                        left: pos.x,
                        top: pos.y,
                        right: pos.x + mode.dmPelsWidth as i32,
                        bottom: pos.y + mode.dmPelsHeight as i32,
                    });
                }
            }
        }
    }
    // SAFETY: only reads metrics.
    unsafe {
        let x = GetSystemMetrics(SM_XVIRTUALSCREEN);
        let y = GetSystemMetrics(SM_YVIRTUALSCREEN);
        Some(RECT {
            left: x,
            top: y,
            right: x + GetSystemMetrics(SM_CXVIRTUALSCREEN),
            bottom: y + GetSystemMetrics(SM_CYVIRTUALSCREEN),
        })
    }
}

/// The point belongs to a window of this app: foreign input is not allowed there (so that nobody
/// presses "Allow", "Stop" or "Hang up").
fn own_window_at(x: i32, y: i32) -> bool {
    // SAFETY: only asks the system about the window under the point.
    unsafe {
        let hwnd = WindowFromPoint(POINT { x, y });
        if hwnd.0.is_null() {
            return false;
        }
        let root = GetAncestor(hwnd, GA_ROOT);
        let mut pid = 0u32;
        GetWindowThreadProcessId(if root.0.is_null() { hwnd } else { root }, Some(&mut pid));
        pid == std::process::id()
    }
}

fn cursor() -> Option<(i32, i32)> {
    let mut p = POINT::default();
    // SAFETY: only reads the cursor position.
    unsafe { GetCursorPos(&mut p).ok().map(|()| (p.x, p.y)) }
}

/// Whether a key is held now, by its scan code.
pub fn key_down(scan: u16) -> bool {
    // SAFETY: plain calls with values.
    unsafe {
        let vk = MapVirtualKeyW(u32::from(scan), MAPVK_VSC_TO_VK_EX);
        vk != 0 && GetAsyncKeyState(vk as i32) < 0
    }
}

fn send(inputs: &[INPUT]) {
    // SAFETY: an INPUT array with the right structure size.
    unsafe {
        SendInput(inputs, size_of::<INPUT>() as i32);
    }
}

fn mouse(flags: MOUSE_EVENT_FLAGS, data: i32) -> INPUT {
    INPUT {
        r#type: INPUT_MOUSE,
        Anonymous: INPUT_0 {
            mi: MOUSEINPUT {
                dx: 0,
                dy: 0,
                mouseData: data as u32,
                dwFlags: flags,
                time: 0,
                dwExtraInfo: 0,
            },
        },
    }
}

impl Injector {
    /// Foreign input is not accepted now: the person at the computer is moving the mouse.
    fn paused(&mut self) -> bool {
        let now = Instant::now();
        if let (Some(last), Some(cur)) = (self.last, cursor())
            && ((last.0 - cur.0).abs() > 8 || (last.1 - cur.1).abs() > 8)
        {
            self.paused_until = Some(now + OVERRIDE);
            self.last = Some(cur);
        }
        self.paused_until.is_some_and(|t| now < t)
    }

    /// Cursor to a point (fractions 0…1 of the target).
    pub fn move_to(&mut self, target: &Target, x: f64, y: f64) {
        if self.paused() {
            return;
        }
        let Some(r) = rect(target) else { return };
        let px = r.left + ((r.right - r.left) as f64 * x.clamp(0.0, 1.0)) as i32;
        let py = r.top + ((r.bottom - r.top) as f64 * y.clamp(0.0, 1.0)) as i32;
        if own_window_at(px, py) {
            return;
        }
        // SAFETY: moves the cursor to a point of the desktop.
        if unsafe { SetCursorPos(px, py) }.is_ok() {
            self.last = Some((px, py));
        }
    }

    fn over_own(&self) -> bool {
        cursor().is_some_and(|(x, y)| own_window_at(x, y))
    }

    pub fn button(&mut self, button: Button, down: bool) {
        // A release always passes, otherwise the button gets stuck.
        if down && (self.paused() || self.over_own()) {
            return;
        }
        let flags = match (button, down) {
            (Button::Left, true) => MOUSEEVENTF_LEFTDOWN,
            (Button::Left, false) => MOUSEEVENTF_LEFTUP,
            (Button::Right, true) => MOUSEEVENTF_RIGHTDOWN,
            (Button::Right, false) => MOUSEEVENTF_RIGHTUP,
            (Button::Middle, true) => MOUSEEVENTF_MIDDLEDOWN,
            (Button::Middle, false) => MOUSEEVENTF_MIDDLEUP,
        };
        send(&[mouse(flags, 0)]);
    }

    /// Wheel: `notches` clicks, up is positive.
    pub fn wheel(&mut self, notches: i32) {
        if self.paused() || self.over_own() {
            return;
        }
        send(&[mouse(MOUSEEVENTF_WHEEL, notches.clamp(-20, 20) * 120)]);
    }

    /// A key by its scan code (high byte `0xE0` marks an extended one).
    pub fn key(&mut self, scan: u16, down: bool) {
        if down && self.paused() {
            return;
        }
        let mut flags = KEYEVENTF_SCANCODE;
        if scan & 0xFF00 == 0xE000 {
            flags |= KEYEVENTF_EXTENDEDKEY;
        }
        if !down {
            flags |= KEYEVENTF_KEYUP;
        }
        send(&[INPUT {
            r#type: INPUT_KEYBOARD,
            Anonymous: INPUT_0 {
                ki: KEYBDINPUT {
                    wVk: VIRTUAL_KEY(0),
                    wScan: scan & 0xFF,
                    dwFlags: flags | KEYBD_EVENT_FLAGS(0),
                    time: 0,
                    dwExtraInfo: 0,
                },
            },
        }]);
    }
}
