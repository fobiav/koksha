//! What the person at the computer does while somebody else controls it: the emergency stop from
//! the keyboard (Esc twice or Ctrl+Alt+Esc) and the movements of the real mouse, which silence the
//! foreign input. What the controller sends is marked by the system and does not count.

use std::sync::atomic::{AtomicBool, AtomicI32, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use windows::Win32::Foundation::{LPARAM, LRESULT, POINT, WPARAM};
use windows::Win32::System::SystemInformation::GetTickCount64;
use windows::Win32::UI::Input::KeyboardAndMouse::{
    GetAsyncKeyState, VK_CONTROL, VK_ESCAPE, VK_MENU,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CallNextHookEx, DispatchMessageW, GetCursorPos, HC_ACTION, KBDLLHOOKSTRUCT, LLKHF_INJECTED,
    LLMHF_INJECTED, MSG, MSLLHOOKSTRUCT, MWMO_INPUTAVAILABLE, MsgWaitForMultipleObjectsEx,
    PM_REMOVE, PeekMessageW, QS_ALLINPUT, SetWindowsHookExW, UnhookWindowsHookEx, WH_KEYBOARD_LL,
    WH_MOUSE_LL, WM_KEYDOWN, WM_MOUSEMOVE, WM_SYSKEYDOWN,
};

const DOUBLE_MS: u64 = 700;

/// The real mouse was used: foreign input is silent for this long.
const OVERRIDE_MS: u64 = 1000;
/// A mouse that trembles on the table is not used: that many pixels within [`TREMBLE_MS`].
const MOVED: i32 = 8;
const TREMBLE_MS: u64 = 300;

static LAST_ESC: AtomicU64 = AtomicU64::new(0);
static MOUSE_AT: AtomicU64 = AtomicU64::new(0);
static MOUSE_WAY: AtomicI32 = AtomicI32::new(0);
static BUSY_UNTIL: AtomicU64 = AtomicU64::new(0);
static PRESSED: AtomicBool = AtomicBool::new(false);
static WATCH: Mutex<Option<Arc<AtomicBool>>> = Mutex::new(None);

unsafe extern "system" fn on_key(code: i32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    let down = wp.0 as u32 == WM_KEYDOWN || wp.0 as u32 == WM_SYSKEYDOWN;
    // SAFETY: with HC_ACTION the system passes a KBDLLHOOKSTRUCT; the rest is asking for key states
    // and passing on.
    unsafe {
        if code == HC_ACTION as i32 && down {
            let k = &*(lp.0 as *const KBDLLHOOKSTRUCT);
            if !k.flags.contains(LLKHF_INJECTED) && k.vkCode == u32::from(VK_ESCAPE.0) {
                let held = |vk: u16| GetAsyncKeyState(i32::from(vk)) < 0;
                let now = GetTickCount64();
                let prev = LAST_ESC.swap(now, Ordering::Relaxed);
                if now - prev < DOUBLE_MS || (held(VK_CONTROL.0) && held(VK_MENU.0)) {
                    LAST_ESC.store(0, Ordering::Relaxed);
                    PRESSED.store(true, Ordering::Relaxed);
                }
            }
        }
        CallNextHookEx(None, code, wp, lp)
    }
}

unsafe extern "system" fn on_mouse(code: i32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    // SAFETY: with HC_ACTION the system passes a MSLLHOOKSTRUCT; the rest is asking for the time and
    // the cursor, and passing on.
    unsafe {
        if code == HC_ACTION as i32 {
            let m = &*(lp.0 as *const MSLLHOOKSTRUCT);
            if m.flags & LLMHF_INJECTED == 0 {
                let now = GetTickCount64();
                let mut used = true;
                if wp.0 as u32 == WM_MOUSEMOVE {
                    // The cursor has not moved yet.
                    let mut from = POINT::default();
                    let _ = GetCursorPos(&mut from);
                    let way = (m.pt.x - from.x).abs() + (m.pt.y - from.y).abs();
                    let before = if now - MOUSE_AT.swap(now, Ordering::Relaxed) < TREMBLE_MS {
                        MOUSE_WAY.load(Ordering::Relaxed)
                    } else {
                        0
                    };
                    let all = before.saturating_add(way);
                    MOUSE_WAY.store(all, Ordering::Relaxed);
                    used = all > MOVED;
                }
                if used {
                    BUSY_UNTIL.store(now + OVERRIDE_MS, Ordering::Relaxed);
                }
            }
        }
        CallNextHookEx(None, code, wp, lp)
    }
}

/// The person at the computer is using the mouse now.
pub fn at_mouse() -> bool {
    // SAFETY: only asks for the time.
    unsafe { GetTickCount64() < BUSY_UNTIL.load(Ordering::Relaxed) }
}

/// Whether the stop was pressed since the last question.
pub fn take() -> bool {
    PRESSED.swap(false, Ordering::Relaxed)
}

pub fn watch(on: bool) {
    let mut guard = WATCH.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(stop) = guard.take() {
        stop.store(true, Ordering::Relaxed);
    }
    PRESSED.store(false, Ordering::Relaxed);
    LAST_ESC.store(0, Ordering::Relaxed);
    BUSY_UNTIL.store(0, Ordering::Relaxed);
    if !on {
        return;
    }
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    let _ = std::thread::Builder::new()
        .name("owner-input".into())
        .spawn(move || {
            // SAFETY: the hooks live in this thread, which has a message queue.
            unsafe {
                let hooks = [
                    SetWindowsHookExW(WH_KEYBOARD_LL, Some(on_key), None, 0),
                    SetWindowsHookExW(WH_MOUSE_LL, Some(on_mouse), None, 0),
                ];
                let mut msg = MSG::default();
                while !flag.load(Ordering::Relaxed) {
                    while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                        DispatchMessageW(&msg);
                    }
                    // The mouse of the whole system waits for the hook: it wakes the thread at once.
                    MsgWaitForMultipleObjectsEx(None, 50, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
                }
                for hook in hooks.into_iter().flatten() {
                    let _ = UnhookWindowsHookEx(hook);
                }
            }
        });
    *guard = Some(stop);
}
