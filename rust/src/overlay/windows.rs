//! The drawings window on Windows: a layered frameless window (`UpdateLayeredWindow`) that input
//! passes through. Lives in its own thread and follows the place of the shared window.

use std::ptr;
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::sync::{Mutex, MutexGuard};
use std::time::Duration;

use windows::Win32::Foundation::{COLORREF, HWND, LPARAM, LRESULT, POINT, RECT, SIZE, WPARAM};
use windows::Win32::Graphics::Gdi::{
    AC_SRC_ALPHA, AC_SRC_OVER, BI_RGB, BITMAPINFO, BITMAPINFOHEADER, BLENDFUNCTION,
    CreateCompatibleDC, CreateDIBSection, DIB_RGB_COLORS, DeleteDC, DeleteObject, HGDIOBJ,
    SelectObject,
};
use windows::Win32::System::Threading::GetCurrentProcessId;
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, GW_HWNDNEXT, GW_HWNDPREV,
    GWL_EXSTYLE, GetClassNameW, GetTopWindow, GetWindow, GetWindowLongPtrW,
    GetWindowThreadProcessId, HWND_TOP, HWND_TOPMOST, IsIconic, IsWindowVisible, MSG, PM_REMOVE,
    PeekMessageW, RegisterClassW, SW_HIDE, SW_SHOWNOACTIVATE, SWP_NOACTIVATE, SWP_NOMOVE,
    SWP_NOSIZE, SetWindowDisplayAffinity, SetWindowPos, ShowWindow, TranslateMessage, ULW_ALPHA,
    UpdateLayeredWindow, WDA_EXCLUDEFROMCAPTURE, WNDCLASSW, WS_EX_LAYERED, WS_EX_NOACTIVATE,
    WS_EX_TOOLWINDOW, WS_EX_TOPMOST, WS_EX_TRANSPARENT, WS_POPUP,
};
use windows::core::w;

use super::Patch;
use crate::input::{self, Target};

/// How often to check whether the shared window has moved.
const FOLLOW: Duration = Duration::from_millis(60);

struct Scene {
    target: Target,
    patch: Patch,
}

static SENDER: Mutex<Option<Sender<Scene>>> = Mutex::new(None);

fn sender() -> MutexGuard<'static, Option<Sender<Scene>>> {
    SENDER.lock().unwrap_or_else(|e| e.into_inner())
}

pub fn show(target: Target, patch: Patch) -> bool {
    let mut guard = sender();
    let scene = Scene { target, patch };
    let scene = match guard.as_ref() {
        Some(tx) => match tx.send(scene) {
            Ok(()) => return true,
            // The thread ended (the shared window was closed): start a new one.
            Err(mpsc::SendError(scene)) => scene,
        },
        None => scene,
    };
    let (tx, rx) = mpsc::channel();
    let spawned = std::thread::Builder::new()
        .name("overlay".into())
        .spawn(move || run(scene, &rx))
        .is_ok();
    *guard = spawned.then_some(tx);
    spawned
}

/// The channel closes: the thread removes the window and ends.
pub fn hide() {
    *sender() = None;
}

fn run(mut scene: Scene, rx: &mpsc::Receiver<Scene>) {
    let Some(hwnd) = create(matches!(scene.target, Target::Screen(_))) else {
        return;
    };
    let mut drawn: Option<RECT> = None;
    let mut dirty = true;
    loop {
        pump();
        // The window was closed or the screen disconnected.
        let Some(rect) = input::windows::rect(&scene.target) else {
            break;
        };
        let visible = target_visible(&scene.target);
        if visible && (dirty || drawn != Some(rect)) {
            if dirty {
                paint(hwnd, &scene.patch, &rect);
            } else {
                place(hwnd, &scene.patch, &rect);
            }
            drawn = Some(rect);
            dirty = false;
        }
        // SAFETY: our own window created in this thread.
        unsafe {
            let _ = ShowWindow(hwnd, if visible { SW_SHOWNOACTIVATE } else { SW_HIDE });
        }
        if visible {
            raise(hwnd, &scene.target);
        }
        match rx.recv_timeout(FOLLOW) {
            Ok(next) => {
                // Several could arrive while drawing: the last one is needed.
                scene = rx.try_iter().last().unwrap_or(next);
                dirty = true;
            }
            Err(RecvTimeoutError::Timeout) => {}
            Err(RecvTimeoutError::Disconnected) => break,
        }
    }
    // SAFETY: our own window created in this thread.
    unsafe {
        let _ = DestroyWindow(hwnd);
    }
}

/// Place of the picture on the desktop.
fn corner(p: &Patch, rect: &RECT) -> POINT {
    POINT {
        x: rect.left + p.x,
        y: rect.top + p.y,
    }
}

unsafe extern "system" fn wnd_proc(hwnd: HWND, msg: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    // SAFETY: ordinary default handling.
    unsafe { DefWindowProcW(hwnd, msg, wp, lp) }
}

fn create(topmost: bool) -> Option<HWND> {
    let class = w!("KokshaOverlay");
    let mut style = WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE;
    if topmost {
        style |= WS_EX_TOPMOST;
    }
    // SAFETY: a class and window with static names; registering the class again simply returns an
    // error.
    unsafe {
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
        .ok()
    }
}

fn pump() {
    let mut msg = MSG::default();
    // SAFETY: the message queue of our own thread.
    unsafe {
        while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
            let _ = TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
    }
}

fn target_visible(target: &Target) -> bool {
    match target {
        Target::Screen(_) => true,
        Target::Window(h) => {
            let h = HWND(*h as *mut _);
            // SAFETY: only asks about the window state.
            unsafe { IsWindowVisible(h).as_bool() && !IsIconic(h).as_bool() }
        }
    }
}

/// Keep the drawings right above the shared window (for a screen, above everything).
fn raise(hwnd: HWND, target: &Target) {
    let flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE;
    // SAFETY: the order of our own windows; foreign ones are only read.
    unsafe {
        let after = match target {
            Target::Screen(_) => under_own(hwnd),
            Target::Window(h) => {
                let prev = GetWindow(HWND(*h as *mut _), GW_HWNDPREV).unwrap_or_default();
                if prev == hwnd {
                    return;
                }
                let topmost = !prev.0.is_null()
                    && GetWindowLongPtrW(prev, GWL_EXSTYLE) as u32 & WS_EX_TOPMOST.0 != 0;
                // Behind an always-on-top window we would become one ourselves.
                if prev.0.is_null() || topmost {
                    HWND_TOP
                } else {
                    prev
                }
            }
        };
        let _ = SetWindowPos(hwnd, Some(after), 0, 0, 0, 0, flags);
    }
}

/// Behind which window to put `hwnd`, so that it is above foreign programs but below our own
/// always-on-top windows (the toolbar).
pub fn under_own(hwnd: HWND) -> HWND {
    let mut place = HWND_TOPMOST;
    // SAFETY: only asks about windows; a vanished window returns an error.
    unsafe {
        let mut next = GetTopWindow(None);
        while let Ok(h) = next
            && GetWindowLongPtrW(h, GWL_EXSTYLE) as u32 & WS_EX_TOPMOST.0 != 0
        {
            let mut process = 0;
            GetWindowThreadProcessId(h, Some(&mut process));
            let mut class = [0; 32];
            let len = GetClassNameW(h, &mut class) as usize;
            let overlay = String::from_utf16_lossy(&class[..len]).starts_with("KokshaOverlay");
            if h != hwnd
                && process == GetCurrentProcessId()
                && !overlay
                && IsWindowVisible(h).as_bool()
            {
                place = h;
            }
            next = GetWindow(h, GW_HWNDNEXT);
        }
    }
    place
}

fn place(hwnd: HWND, patch: &Patch, rect: &RECT) {
    let at = corner(patch, rect);
    // SAFETY: only the place of our own layered window, the picture stays.
    unsafe {
        let _ = UpdateLayeredWindow(
            hwnd,
            None,
            Some(&at),
            None,
            None,
            None,
            COLORREF(0),
            None,
            ULW_ALPHA,
        );
    }
}

fn paint(hwnd: HWND, patch: &Patch, rect: &RECT) {
    let (width, height) = (patch.width as i32, patch.height as i32);
    let info = BITMAPINFO {
        bmiHeader: BITMAPINFOHEADER {
            biSize: size_of::<BITMAPINFOHEADER>() as u32,
            biWidth: width,
            // Negative height: rows from top to bottom.
            biHeight: -height,
            biPlanes: 1,
            biBitCount: 32,
            biCompression: BI_RGB.0,
            ..Default::default()
        },
        ..Default::default()
    };
    // SAFETY: the DIB memory is exactly width × height × 4 bytes, like the picture; all GDI objects
    // are released right here.
    unsafe {
        let dc = CreateCompatibleDC(None);
        let mut bits = ptr::null_mut();
        if let Ok(bitmap) = CreateDIBSection(Some(dc), &info, DIB_RGB_COLORS, &mut bits, None, 0)
            && !bits.is_null()
        {
            let out = std::slice::from_raw_parts_mut(bits.cast::<u8>(), patch.rgba.len());
            // RGBA → BGRA, opacity already multiplied.
            for (dst, src) in out.chunks_exact_mut(4).zip(patch.rgba.chunks_exact(4)) {
                dst.copy_from_slice(&[src[2], src[1], src[0], src[3]]);
            }
            let old = SelectObject(dc, HGDIOBJ(bitmap.0));
            let at = corner(patch, rect);
            let size = SIZE {
                cx: width,
                cy: height,
            };
            let blend = BLENDFUNCTION {
                BlendOp: AC_SRC_OVER as u8,
                BlendFlags: 0,
                SourceConstantAlpha: 255,
                AlphaFormat: AC_SRC_ALPHA as u8,
            };
            let _ = UpdateLayeredWindow(
                hwnd,
                None,
                Some(&at),
                Some(&size),
                Some(dc),
                Some(&POINT::default()),
                COLORREF(0),
                Some(&blend),
                ULW_ALPHA,
            );
            SelectObject(dc, old);
            let _ = DeleteObject(HGDIOBJ(bitmap.0));
        }
        let _ = DeleteDC(dc);
        // The window does not get into the stream: viewers draw these strokes themselves. Repeated
        // every time: secret chat protection changes this for all windows.
        let _ = SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE);
    }
}
