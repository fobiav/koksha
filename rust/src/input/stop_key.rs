//! Emergency stop of remote control from the owner's keyboard: Esc twice or Ctrl+Alt+Esc. Presses
//! sent by the controller do not count.

use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use windows::Win32::Foundation::{LPARAM, LRESULT, WPARAM};
use windows::Win32::System::SystemInformation::GetTickCount64;
use windows::Win32::UI::Input::KeyboardAndMouse::{
    GetAsyncKeyState, VK_CONTROL, VK_ESCAPE, VK_MENU,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CallNextHookEx, DispatchMessageW, HC_ACTION, KBDLLHOOKSTRUCT, LLKHF_INJECTED, MSG, PM_REMOVE,
    PeekMessageW, SetWindowsHookExW, UnhookWindowsHookEx, WH_KEYBOARD_LL, WM_KEYDOWN,
    WM_SYSKEYDOWN,
};

const DOUBLE_MS: u64 = 700;

static LAST_ESC: AtomicU64 = AtomicU64::new(0);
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
    if !on {
        return;
    }
    let stop = Arc::new(AtomicBool::new(false));
    let flag = stop.clone();
    let _ = std::thread::Builder::new()
        .name("stop-key".into())
        .spawn(move || {
            // SAFETY: the hook lives in this thread, which has a message queue.
            unsafe {
                let Ok(hook) = SetWindowsHookExW(WH_KEYBOARD_LL, Some(on_key), None, 0) else {
                    return;
                };
                let mut msg = MSG::default();
                while !flag.load(Ordering::Relaxed) {
                    while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                        DispatchMessageW(&msg);
                    }
                    std::thread::sleep(Duration::from_millis(5));
                }
                let _ = UnhookWindowsHookEx(hook);
            }
        });
    *guard = Some(stop);
}
