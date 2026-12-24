//! Drawing with the mouse right on the own screen: an invisible window over the shared source
//! catches the mouse while drawing; the drawings themselves lie in the drawings window above it.

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, Receiver, Sender};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use windows::Win32::Foundation::{COLORREF, HWND, LPARAM, LRESULT, WPARAM};
use windows::Win32::UI::Input::KeyboardAndMouse::{
    MOD_CONTROL, MOD_NOREPEAT, MOD_SHIFT, RegisterHotKey, ReleaseCapture, SetCapture,
    UnregisterHotKey, VK_ESCAPE,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, IDC_CROSS, LWA_ALPHA,
    LoadCursorW, MSG, MWMO_INPUTAVAILABLE, MsgWaitForMultipleObjectsEx, PM_REMOVE, PeekMessageW,
    QS_ALLINPUT, RegisterClassW, SW_SHOWNOACTIVATE, SWP_NOACTIVATE, SetCursor,
    SetLayeredWindowAttributes, SetWindowDisplayAffinity, SetWindowPos, ShowWindow,
    WDA_EXCLUDEFROMCAPTURE, WM_HOTKEY, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_MOUSEMOVE, WM_RBUTTONDOWN,
    WM_SETCURSOR, WNDCLASSW, WS_EX_LAYERED, WS_EX_NOACTIVATE, WS_EX_TOOLWINDOW, WS_EX_TOPMOST,
    WS_POPUP,
};
use windows::core::w;

use super::{Pointer, PointerKind};
use crate::input::{self, Target};

static EVENTS: Mutex<Option<Sender<(PointerKind, i32, i32)>>> = Mutex::new(None);
static STOP: Mutex<Option<Arc<AtomicBool>>> = Mutex::new(None);
static HOTKEY: Mutex<Option<Arc<AtomicBool>>> = Mutex::new(None);

fn put<T>(slot: &Mutex<Option<T>>, value: Option<T>) -> Option<T> {
    std::mem::replace(&mut *slot.lock().unwrap_or_else(|e| e.into_inner()), value)
}

fn push(kind: PointerKind, x: i32, y: i32) {
    if let Some(tx) = EVENTS.lock().unwrap_or_else(|e| e.into_inner()).as_ref() {
        let _ = tx.send((kind, x, y));
    }
}

unsafe extern "system" fn wnd_proc(hwnd: HWND, msg: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    let x = i32::from(lp.0 as i16);
    let y = i32::from((lp.0 >> 16) as i16);
    // SAFETY: messages of our own window in our own thread.
    unsafe {
        match msg {
            WM_LBUTTONDOWN => {
                SetCapture(hwnd);
                push(PointerKind::Down, x, y);
            }
            // 1: the left button is pressed.
            WM_MOUSEMOVE if wp.0 & 1 != 0 => push(PointerKind::Move, x, y),
            WM_LBUTTONUP => {
                let _ = ReleaseCapture();
                push(PointerKind::Up, x, y);
            }
            WM_RBUTTONDOWN => push(PointerKind::Stop, x, y),
            WM_SETCURSOR => {
                if let Ok(c) = LoadCursorW(None, IDC_CROSS) {
                    SetCursor(Some(c));
                }
                return LRESULT(1);
            }
            _ => return DefWindowProcW(hwnd, msg, wp, lp),
        }
    }
    LRESULT(0)
}

pub fn start(target: Target, sink: impl Fn(Pointer) + Send + 'static) -> bool {
    stop();
    let flag = Arc::new(AtomicBool::new(false));
    let (tx, rx) = mpsc::channel();
    put(&EVENTS, Some(tx));
    let stop = flag.clone();
    let ok = std::thread::Builder::new()
        .name("overlay-pointer".into())
        .spawn(move || run(&target, &rx, &stop, &sink))
        .is_ok();
    put(&STOP, Some(flag));
    ok
}

pub fn stop() {
    if let Some(flag) = put(&STOP, None) {
        flag.store(true, Ordering::Relaxed);
    }
}

fn run(
    target: &Target,
    rx: &Receiver<(PointerKind, i32, i32)>,
    stop: &AtomicBool,
    sink: &impl Fn(Pointer),
) {
    let finish = || {
        sink(Pointer {
            kind: PointerKind::Stop,
            x: 0.0,
            y: 0.0,
        });
    };
    let class = w!("KokshaOverlayPointer");
    let style = WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_TOPMOST;
    // SAFETY: our own class and window; the window lives until the end of this function.
    let hwnd = unsafe {
        RegisterClassW(&WNDCLASSW {
            lpfnWndProc: Some(wnd_proc),
            lpszClassName: class,
            ..Default::default()
        });
        CreateWindowExW(
            style,
            class,
            w!(""),
            WS_POPUP,
            0,
            0,
            1,
            1,
            None,
            None,
            None,
            None,
        )
    };
    let Ok(hwnd) = hwnd else { return finish() };
    super::windows::not_full_screen(hwnd);
    // SAFETY: our own window; almost transparent but catches the mouse. Esc is ours while drawing.
    unsafe {
        let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 1, LWA_ALPHA);
        let _ = SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE);
        let _ = RegisterHotKey(None, 1, MOD_NOREPEAT, u32::from(VK_ESCAPE.0));
    }
    let mut asked = false;
    while !stop.load(Ordering::Relaxed) && !asked {
        let Some(r) = input::windows::rect(target) else {
            break;
        };
        let (w, h) = ((r.right - r.left).max(1), (r.bottom - r.top).max(1));
        // SAFETY: our own window and message queue.
        unsafe {
            let _ = SetWindowPos(
                hwnd,
                // The toolbar stays above the window.
                Some(super::windows::under_own(hwnd)),
                r.left,
                r.top,
                w,
                h,
                SWP_NOACTIVATE,
            );
            let _ = ShowWindow(hwnd, SW_SHOWNOACTIVATE);
        }
        asked = pump();
        for (kind, x, y) in rx.try_iter() {
            if kind == PointerKind::Stop {
                asked = true;
                break;
            }
            sink(Pointer {
                kind,
                x: f64::from(x) / f64::from(w),
                y: f64::from(y) / f64::from(h),
            });
        }
        // Wake up on every mouse movement: the more points, the smoother the line. SAFETY: waits
        // for messages of our own thread.
        unsafe {
            MsgWaitForMultipleObjectsEx(None, 30, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
        }
    }
    // SAFETY: our own window and this thread's hotkey.
    unsafe {
        let _ = UnregisterHotKey(None, 1);
        let _ = DestroyWindow(hwnd);
    }
    finish();
}

/// Handle the messages of the thread; `true` if the registered key was pressed.
fn pump() -> bool {
    let mut msg = MSG::default();
    let mut hot = false;
    // SAFETY: the message queue of our own thread.
    unsafe {
        while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
            hot |= msg.message == WM_HOTKEY;
            DispatchMessageW(&msg);
        }
    }
    hot
}

/// Ctrl+Shift+D in any program while sharing.
pub fn watch_hotkey(sink: impl Fn() + Send + 'static) {
    unwatch_hotkey();
    let flag = Arc::new(AtomicBool::new(false));
    let stop = flag.clone();
    let _ = std::thread::Builder::new()
        .name("overlay-hotkey".into())
        .spawn(move || {
            // SAFETY: a hotkey of this thread, removed at the end.
            unsafe {
                if RegisterHotKey(
                    None,
                    2,
                    MOD_CONTROL | MOD_SHIFT | MOD_NOREPEAT,
                    u32::from(b'D'),
                )
                .is_err()
                {
                    return;
                }
                while !stop.load(Ordering::Relaxed) {
                    if pump() {
                        sink();
                    }
                    std::thread::sleep(Duration::from_millis(50));
                }
                let _ = UnregisterHotKey(None, 2);
            }
        });
    put(&HOTKEY, Some(flag));
}

pub fn unwatch_hotkey() {
    if let Some(flag) = put(&HOTKEY, None) {
        flag.store(true, Ordering::Relaxed);
    }
}
