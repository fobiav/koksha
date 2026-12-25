//! What the person at the computer does while somebody else controls it: the emergency stop from
//! the keyboard (Esc twice or Ctrl+Alt+Esc) and the movements of the real mouse, which silence the
//! foreign input. What the controller sends is marked ([`MARK`]) and does not count.
//!
//! The system only tells about the input (raw input). A hook would see it too, but the mouse of the
//! whole computer waits for a hook: while the processor was busy, the controlled cursor lagged.

use std::cell::Cell;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use windows::Win32::Foundation::{HWND, LPARAM, LRESULT, WPARAM};
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::SystemInformation::GetTickCount64;
use windows::Win32::System::Threading::{
    GetCurrentThread, SetThreadPriority, THREAD_PRIORITY_HIGHEST,
};
use windows::Win32::UI::Input::KeyboardAndMouse::{
    GetAsyncKeyState, VK_CONTROL, VK_ESCAPE, VK_MENU,
};
use windows::Win32::UI::Input::{
    GetRawInputData, HRAWINPUT, MOUSE_MOVE_ABSOLUTE, RAWINPUT, RAWINPUTDEVICE, RAWINPUTHEADER,
    RAWKEYBOARD, RAWMOUSE, RID_INPUT, RIDEV_INPUTSINK, RIDEV_REMOVE, RIM_TYPEKEYBOARD,
    RIM_TYPEMOUSE, RegisterRawInputDevices,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, HWND_MESSAGE, MSG,
    MWMO_INPUTAVAILABLE, MsgWaitForMultipleObjectsEx, PM_REMOVE, PeekMessageW, QS_ALLINPUT,
    RI_KEY_BREAK, RegisterClassW, WINDOW_EX_STYLE, WINDOW_STYLE, WM_INPUT, WNDCLASSW,
};
use windows::core::w;

/// In everything that is sent for the controller.
pub const MARK: usize = 0x4B4F_4B41;

const DOUBLE_MS: u64 = 700;

/// The real mouse was used: foreign input is silent for this long.
const OVERRIDE_MS: u64 = 1000;
/// A mouse that trembles on the table is not used: that many steps within [`TREMBLE_MS`].
const MOVED: u32 = 16;
const TREMBLE_MS: u64 = 300;
/// Input of no device without the mark so soon after ours is taken for ours.
const OURS_MS: u64 = 50;

static BUSY_UNTIL: AtomicU64 = AtomicU64::new(0);
static SENT: AtomicU64 = AtomicU64::new(0);
static TAKEN: AtomicU32 = AtomicU32::new(0);
static PRESSED: AtomicBool = AtomicBool::new(false);
static WATCH: Mutex<Option<Arc<AtomicBool>>> = Mutex::new(None);

fn now() -> u64 {
    // SAFETY: only asks for the time.
    unsafe { GetTickCount64() }
}

/// The person at the computer is using the mouse now.
pub fn at_mouse() -> bool {
    now() < BUSY_UNTIL.load(Ordering::Relaxed)
}

/// Whether the stop was pressed since the last question.
pub fn take() -> bool {
    PRESSED.swap(false, Ordering::Relaxed)
}

/// How many times the person has taken the mouse since the last question.
pub fn taken() -> u32 {
    TAKEN.swap(0, Ordering::Relaxed)
}

/// Something is being sent for the controller now.
pub fn sending() {
    SENT.store(now(), Ordering::Relaxed);
}

/// How far a mouse has gone within a short time.
#[derive(Clone, Copy, Default)]
struct Way {
    at: u64,
    steps: u32,
}

impl Way {
    /// `true`: it is moved on purpose.
    fn add(&mut self, steps: u32, now: u64) -> bool {
        let before = if now - self.at < TREMBLE_MS {
            self.steps
        } else {
            0
        };
        *self = Self {
            at: now,
            steps: before.saturating_add(steps),
        };
        self.steps > MOVED
    }
}

/// Presses of Esc one after another; a held key repeats itself.
#[derive(Clone, Copy, Default)]
struct Esc {
    held: bool,
    last: u64,
}

impl Esc {
    /// `true`: pressed twice.
    fn key(&mut self, down: bool, now: u64) -> bool {
        let pressed = down && !self.held;
        self.held = down;
        if !pressed {
            return false;
        }
        let twice = self.last != 0 && now - self.last < DOUBLE_MS;
        self.last = if twice { 0 } else { now };
        twice
    }
}

thread_local! {
    static WAY: Cell<Way> = Cell::default();
    static ESC: Cell<Esc> = Cell::default();
}

fn foreign(device: usize, extra: u32) -> bool {
    extra as usize == MARK
        || device == 0 && now().saturating_sub(SENT.load(Ordering::Relaxed)) < OURS_MS
}

fn on_mouse(m: &RAWMOUSE) {
    let now = now();
    // SAFETY: both halves of the union are plain numbers.
    let buttons = unsafe { m.Anonymous.Anonymous.usButtonFlags };
    let steps = if m.usFlags.0 & MOUSE_MOVE_ABSOLUTE.0 != 0 {
        // A tablet or the mouse of a virtual machine tells the place: every message is a movement.
        4
    } else {
        m.lLastX
            .unsigned_abs()
            .saturating_add(m.lLastY.unsigned_abs())
    };
    let mut way = WAY.get();
    let moved = steps > 0 && way.add(steps, now);
    WAY.set(way);
    if (moved || buttons != 0) && BUSY_UNTIL.swap(now + OVERRIDE_MS, Ordering::Relaxed) <= now {
        TAKEN.fetch_add(1, Ordering::Relaxed);
    }
}

fn on_key(k: &RAWKEYBOARD) {
    if k.VKey != VK_ESCAPE.0 {
        return;
    }
    let mut esc = ESC.get();
    let down = u32::from(k.Flags) & RI_KEY_BREAK == 0;
    let twice = esc.key(down, now());
    ESC.set(esc);
    // SAFETY: only asks for the state of keys.
    let held = |vk: u16| unsafe { GetAsyncKeyState(i32::from(vk)) < 0 };
    if twice || down && held(VK_CONTROL.0) && held(VK_MENU.0) {
        PRESSED.store(true, Ordering::Relaxed);
    }
}

unsafe extern "system" fn on_message(hwnd: HWND, msg: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    // SAFETY: the structure is as long as the system is told; the half of the union is chosen by
    // the kind that the system writes.
    unsafe {
        if msg == WM_INPUT {
            let mut raw = RAWINPUT::default();
            let mut size = size_of::<RAWINPUT>() as u32;
            let read = GetRawInputData(
                HRAWINPUT(lp.0 as *mut _),
                RID_INPUT,
                Some((&raw mut raw).cast()),
                &mut size,
                size_of::<RAWINPUTHEADER>() as u32,
            );
            let device = raw.header.hDevice.0 as usize;
            if read != u32::MAX && read != 0 {
                if raw.header.dwType == RIM_TYPEMOUSE.0 {
                    let m = &raw.data.mouse;
                    if !foreign(device, m.ulExtraInformation) {
                        on_mouse(m);
                    }
                } else if raw.header.dwType == RIM_TYPEKEYBOARD.0 {
                    let k = &raw.data.keyboard;
                    if !foreign(device, k.ExtraInformation) {
                        on_key(k);
                    }
                }
            }
        }
        DefWindowProcW(hwnd, msg, wp, lp)
    }
}

/// The mouse and the keyboard on the page of ordinary devices.
fn devices(
    flags: windows::Win32::UI::Input::RAWINPUTDEVICE_FLAGS,
    to: HWND,
) -> [RAWINPUTDEVICE; 2] {
    [2, 6].map(|usage| RAWINPUTDEVICE {
        usUsagePage: 1,
        usUsage: usage,
        dwFlags: flags,
        hwndTarget: to,
    })
}

fn listen(stop: &AtomicBool) -> windows::core::Result<()> {
    let one = size_of::<RAWINPUTDEVICE>() as u32;
    // SAFETY: the window lives in this thread until the end of the function; a class that is already
    // registered is used again.
    unsafe {
        let _ = SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_HIGHEST);
        let module = GetModuleHandleW(None)?.into();
        let class = WNDCLASSW {
            lpfnWndProc: Some(on_message),
            hInstance: module,
            lpszClassName: w!("koksha-owner-input"),
            ..Default::default()
        };
        RegisterClassW(&class);
        let window = CreateWindowExW(
            WINDOW_EX_STYLE(0),
            class.lpszClassName,
            None,
            WINDOW_STYLE(0),
            0,
            0,
            0,
            0,
            Some(HWND_MESSAGE),
            None,
            Some(module),
            None,
        )?;
        let asked = RegisterRawInputDevices(&devices(RIDEV_INPUTSINK, window), one);
        let mut msg = MSG::default();
        while asked.is_ok() && !stop.load(Ordering::Relaxed) {
            while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                DispatchMessageW(&msg);
            }
            MsgWaitForMultipleObjectsEx(None, 50, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
        }
        // The next watch may have begun already: then the input is its own now.
        if WATCH.lock().is_ok_and(|w| w.is_none()) {
            let _ = RegisterRawInputDevices(&devices(RIDEV_REMOVE, HWND::default()), one);
        }
        let _ = DestroyWindow(window);
        asked
    }
}

pub fn watch(on: bool) {
    let mut guard = WATCH.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(stop) = guard.take() {
        stop.store(true, Ordering::Relaxed);
    }
    PRESSED.store(false, Ordering::Relaxed);
    BUSY_UNTIL.store(0, Ordering::Relaxed);
    TAKEN.store(0, Ordering::Relaxed);
    if !on {
        return;
    }
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    let _ = std::thread::Builder::new()
        .name("owner-input".into())
        .spawn(move || {
            let _ = listen(&flag);
        });
    *guard = Some(stop);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_trembling_mouse_is_not_used() {
        let mut way = Way::default();
        assert!(!way.add(3, 10_000));
        assert!(!way.add(3, 10_100));
        // A long pause: from the beginning.
        assert!(!way.add(15, 11_000));
        assert!(way.add(2, 11_050));
    }

    #[test]
    fn a_held_esc_is_one_press() {
        let mut esc = Esc::default();
        assert!(!esc.key(true, 1000));
        assert!(!esc.key(true, 1300));
        assert!(!esc.key(false, 1400));
        assert!(esc.key(true, 1500));
        esc.key(false, 1600);
        // The third one begins a new pair.
        assert!(!esc.key(true, 1700));
    }
}
