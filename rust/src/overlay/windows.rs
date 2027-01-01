//! The drawings window on Windows: a see-through frameless window that input passes through. Lives
//! in its own thread and follows the place of the shared window.
//!
//! The picture is put into the window as usual and the system takes its opacity into account.
//! `UpdateLayeredWindow` would be simpler, but the system refuses to keep such windows out of a
//! capture, and viewers would see every drawing twice.

use std::ptr;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::sync::{Mutex, MutexGuard};
use std::time::{Duration, Instant};

use windows::Win32::Foundation::{COLORREF, HANDLE, HWND, LPARAM, LRESULT, POINT, RECT, WPARAM};
use windows::Win32::Graphics::Dwm::{
    DWM_BB_BLURREGION, DWM_BB_ENABLE, DWM_BLURBEHIND, DwmEnableBlurBehindWindow,
};
use windows::Win32::Graphics::Gdi::{
    BI_RGB, BITMAPINFO, BITMAPINFOHEADER, BitBlt, CreateCompatibleDC, CreateDIBSection,
    CreateRectRgn, DIB_RGB_COLORS, DeleteDC, DeleteObject, GetDC, HBITMAP, HDC, HGDIOBJ, ReleaseDC,
    SRCCOPY, SelectObject,
};
use windows::Win32::System::Threading::GetCurrentProcessId;
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, GW_HWNDNEXT, GW_HWNDPREV,
    GWL_EXSTYLE, GetClassNameW, GetForegroundWindow, GetTopWindow, GetWindow, GetWindowLongPtrW,
    GetWindowThreadProcessId, HWND_NOTOPMOST, HWND_TOPMOST, IsIconic, IsWindowVisible, LWA_ALPHA,
    MSG, PM_REMOVE, PeekMessageW, RegisterClassW, SW_HIDE, SW_SHOWNOACTIVATE, SWP_NOACTIVATE,
    SWP_NOMOVE, SWP_NOSIZE, SWP_NOZORDER, SetLayeredWindowAttributes, SetPropW,
    SetWindowDisplayAffinity, SetWindowPos, ShowWindow, TranslateMessage, WDA_EXCLUDEFROMCAPTURE,
    WNDCLASSW, WS_EX_LAYERED, WS_EX_NOACTIVATE, WS_EX_TOOLWINDOW, WS_EX_TOPMOST, WS_EX_TRANSPARENT,
    WS_POPUP,
};
use windows::core::w;

use super::{Layer, Patch};
use crate::input::{self, Target};

/// How often to check whether the shared window has moved.
const FOLLOW: Duration = Duration::from_millis(60);

struct Scene {
    target: Target,
    layer: Layer,
}

/// Whether the system agreed to keep the drawings out of the stream.
static EXCLUDED: AtomicBool = AtomicBool::new(true);

pub fn excluded() -> bool {
    EXCLUDED.load(Ordering::Relaxed)
}

static SENDER: Mutex<Option<Sender<Scene>>> = Mutex::new(None);

fn sender() -> MutexGuard<'static, Option<Sender<Scene>>> {
    SENDER.lock().unwrap_or_else(|e| e.into_inner())
}

pub fn show(target: Target, layer: Layer) -> bool {
    let mut guard = sender();
    let scene = Scene { target, layer };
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

fn run(first: Scene, rx: &mpsc::Receiver<Scene>) {
    let target = first.target;
    let Some(hwnd) = create(matches!(target, Target::Screen(_))) else {
        return;
    };
    let mut canvas: Option<Canvas> = None;
    let mut next = vec![first];
    let mut empty = true;
    let mut drawn: Option<POINT> = None;
    let mut looked: Option<Instant> = None;
    let mut shown = false;
    loop {
        pump();
        // Every patch is only a part of the picture, none may be skipped.
        let mut dirty: Option<RECT> = None;
        let mut fresh = false;
        for scene in next.drain(..) {
            let l = scene.layer;
            if canvas.as_ref().is_none_or(|c| c.size != l.size) {
                canvas = Canvas::new(l.size);
                drawn = None;
            }
            if let Some(c) = &mut canvas {
                let part = c.put(&l.patch);
                dirty = Some(dirty.map_or(part, |d| union(&d, &part)));
            }
            empty = l.empty;
        }
        // The window was closed or the screen disconnected.
        let Some(rect) = input::windows::rect(&target) else {
            break;
        };
        let at = POINT {
            x: rect.left,
            y: rect.top,
        };
        let visible = !empty && target_visible(&target);
        if let Some(c) = &canvas {
            if drawn != Some(at) {
                let (w, h) = (c.size.0 as i32, c.size.1 as i32);
                // SAFETY: the place of our own window.
                let _ = unsafe {
                    SetWindowPos(hwnd, None, at.x, at.y, w, h, SWP_NOACTIVATE | SWP_NOZORDER)
                };
            }
            if drawn.is_none() {
                fresh = true;
                looked = None;
            } else if dirty.is_some() {
                c.show(hwnd, dirty.as_ref());
            }
            drawn = Some(at);
        }
        if looked.is_none_or(|t| t.elapsed() >= FOLLOW) {
            looked = Some(Instant::now());
            // SAFETY: our own window created in this thread. It does not get into the stream:
            // viewers draw these strokes themselves. Repeated, because secret chat protection
            // changes this for all windows.
            unsafe {
                let ok = SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE).is_ok();
                EXCLUDED.store(ok, Ordering::Relaxed);
                let _ = ShowWindow(hwnd, if visible { SW_SHOWNOACTIVATE } else { SW_HIDE });
            }
            // A hidden window keeps nothing of what is put into it; the size could have changed too.
            if visible
                && (!shown || fresh)
                && let Some(c) = &canvas
            {
                c.show(hwnd, None);
            }
            shown = visible;
            if visible {
                raise(hwnd, &target);
            }
        }
        match rx.recv_timeout(FOLLOW) {
            Ok(scene) => {
                // Becomes visible or hidden at once.
                if scene.layer.empty != empty {
                    looked = None;
                }
                // Another source: its own window.
                if scene.target != target {
                    break;
                }
                next.push(scene);
                next.extend(rx.try_iter());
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

fn union(a: &RECT, b: &RECT) -> RECT {
    RECT {
        left: a.left.min(b.left),
        top: a.top.min(b.top),
        right: a.right.max(b.right),
        bottom: a.bottom.max(b.bottom),
    }
}

/// The whole picture over the source; only its changed parts are replaced.
struct Canvas {
    size: (u32, u32),
    dc: HDC,
    bitmap: HBITMAP,
    old: HGDIOBJ,
    bits: *mut u8,
}

impl Canvas {
    fn new(size: (u32, u32)) -> Option<Self> {
        let info = BITMAPINFO {
            bmiHeader: BITMAPINFOHEADER {
                biSize: size_of::<BITMAPINFOHEADER>() as u32,
                biWidth: size.0 as i32,
                // Negative height: rows from top to bottom.
                biHeight: -(size.1 as i32),
                biPlanes: 1,
                biBitCount: 32,
                biCompression: BI_RGB.0,
                ..Default::default()
            },
            ..Default::default()
        };
        // SAFETY: the objects are released in `drop`; the memory of a new DIB is zeroed, that is,
        // transparent.
        unsafe {
            let dc = CreateCompatibleDC(None);
            let mut bits = ptr::null_mut();
            match CreateDIBSection(Some(dc), &info, DIB_RGB_COLORS, &mut bits, None, 0) {
                Ok(bitmap) if !bits.is_null() => Some(Self {
                    size,
                    dc,
                    bitmap,
                    old: SelectObject(dc, HGDIOBJ(bitmap.0)),
                    bits: bits.cast(),
                }),
                _ => {
                    let _ = DeleteDC(dc);
                    None
                }
            }
        }
    }

    /// Replace a part (`Layer::is_valid` has checked that it is inside); returns its place.
    fn put(&mut self, p: &Patch) -> RECT {
        let stride = self.size.0 as usize * 4;
        // SAFETY: the DIB memory is exactly width × height × 4 bytes and belongs to this canvas.
        let out =
            unsafe { std::slice::from_raw_parts_mut(self.bits, stride * self.size.1 as usize) };
        let row = p.width as usize * 4;
        for (y, src) in p.rgba.chunks_exact(row).enumerate() {
            let at = (p.y as usize + y) * stride + p.x as usize * 4;
            // RGBA → BGRA, opacity already multiplied.
            for (dst, src) in out[at..at + row]
                .as_chunks_mut::<4>()
                .0
                .iter_mut()
                .zip(src.as_chunks::<4>().0)
            {
                dst.copy_from_slice(&[src[2], src[1], src[0], src[3]]);
            }
        }
        RECT {
            left: p.x as i32,
            top: p.y as i32,
            right: (p.x + p.width) as i32,
            bottom: (p.y + p.height) as i32,
        }
    }

    /// Give the picture to the window; `dirty`: only this part has changed.
    fn show(&self, hwnd: HWND, dirty: Option<&RECT>) {
        let (w, h) = (self.size.0 as i32, self.size.1 as i32);
        let part = dirty.copied().unwrap_or(RECT {
            left: 0,
            top: 0,
            right: w,
            bottom: h,
        });
        let (x, y) = (part.left, part.top);
        // SAFETY: both contexts are alive, the window is ours.
        unsafe {
            let to = GetDC(Some(hwnd));
            let _ = BitBlt(
                to,
                x,
                y,
                part.right - x,
                part.bottom - y,
                Some(self.dc),
                x,
                y,
                SRCCOPY,
            );
            ReleaseDC(Some(hwnd), to);
        }
    }
}

impl Drop for Canvas {
    fn drop(&mut self) {
        // SAFETY: objects created in `new`, nobody else uses them.
        unsafe {
            SelectObject(self.dc, self.old);
            let _ = DeleteObject(HGDIOBJ(self.bitmap.0));
            let _ = DeleteDC(self.dc);
        }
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
        .inspect(|hwnd| {
            see_through(*hwnd);
            not_full_screen(*hwnd);
        })
        .ok()
    }
}

/// The system shows the window as opaque as its pixels are.
fn see_through(hwnd: HWND) {
    // SAFETY: settings of our own window; the region is empty: nothing behind is blurred.
    unsafe {
        let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 255, LWA_ALPHA);
        let region = CreateRectRgn(0, 0, -1, -1);
        let blur = DWM_BLURBEHIND {
            dwFlags: DWM_BB_ENABLE | DWM_BB_BLURREGION,
            fEnable: true.into(),
            hRgnBlur: region,
            ..Default::default()
        };
        let _ = DwmEnableBlurBehindWindow(hwnd, &blur);
        let _ = DeleteObject(HGDIOBJ(region.0));
    }
}

/// The system takes a window over the whole screen for a game or a film: it turns on "do not
/// disturb" with its icon near the clock and holds notifications back. This property says that the
/// window is not one of those.
pub fn not_full_screen(hwnd: HWND) {
    // SAFETY: a property of our own window, the value is a flag and not a real handle.
    unsafe {
        let _ = SetPropW(
            hwnd,
            w!("NonRudeHWND"),
            Some(HANDLE(ptr::without_provenance_mut(1))),
        );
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
    let below = match target {
        Target::Screen(_) => None,
        Target::Window(h) => ordinary_above(HWND(*h as *mut _), hwnd),
    };
    match below {
        Some(other) => {
            if is_topmost(hwnd) {
                put_after(hwnd, HWND_NOTOPMOST);
            }
            // SAFETY: only asks about the order of windows.
            if unsafe { GetWindow(hwnd, GW_HWNDPREV) }.unwrap_or_default() != other {
                put_after(hwnd, other);
            }
        }
        // Nothing ordinary covers the source, so the drawings may be above everything. This is the
        // only way to get over the active window: the system lets only always-on-top windows there.
        None => {
            // A place behind such a window does not make ours one of them, this has to come first.
            if !is_topmost(hwnd) {
                put_after(hwnd, HWND_TOPMOST);
            }
            put_after(hwnd, under_own(hwnd));
        }
    }
}

/// The nearest visible window over `window` that is not an always-on-top one; `own` does not count.
/// Nothing ordinary is ever over the active window.
fn ordinary_above(window: HWND, own: HWND) -> Option<HWND> {
    // SAFETY: only asks about windows; a vanished window returns an error.
    unsafe {
        if GetForegroundWindow() == window {
            return None;
        }
        let mut next = GetWindow(window, GW_HWNDPREV);
        while let Ok(h) = next
            && (h == own || !is_topmost(h))
        {
            if h != own && IsWindowVisible(h).as_bool() {
                return Some(h);
            }
            next = GetWindow(h, GW_HWNDPREV);
        }
    }
    None
}

fn is_topmost(hwnd: HWND) -> bool {
    // SAFETY: only asks about the window style.
    unsafe { GetWindowLongPtrW(hwnd, GWL_EXSTYLE) as u32 & WS_EX_TOPMOST.0 != 0 }
}

/// Put our window right behind another one or to a special place.
fn put_after(hwnd: HWND, place: HWND) {
    let flags = SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE;
    // SAFETY: the order of our own window.
    let _ = unsafe { SetWindowPos(hwnd, Some(place), 0, 0, 0, 0, flags) };
}

/// Behind which window to put `hwnd`, so that it is above foreign programs but below our own
/// always-on-top windows (the toolbar).
pub fn under_own(hwnd: HWND) -> HWND {
    let mut place = HWND_TOPMOST;
    // SAFETY: only asks about windows; a vanished window returns an error.
    unsafe {
        let mut next = GetTopWindow(None);
        while let Ok(h) = next
            && is_topmost(h)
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

#[cfg(test)]
mod tests {
    use windows::Win32::Graphics::Gdi::GetPixel;
    use windows::Win32::UI::WindowsAndMessaging::{
        FindWindowW, SetForegroundWindow, WDA_NONE, WS_OVERLAPPEDWINDOW, WS_VISIBLE,
    };

    use super::*;

    const RED: u32 = 0x0000ff;

    fn wait(ms: u64) {
        for _ in 0..ms / 10 {
            pump();
            std::thread::sleep(Duration::from_millis(10));
        }
    }

    /// The colour of a screen pixel as a screen recorder sees it.
    fn pixel(x: i32, y: i32) -> u32 {
        // SAFETY: the DC of the whole screen, released right here.
        unsafe {
            let dc = GetDC(None);
            let c = GetPixel(dc, x, y);
            ReleaseDC(None, dc);
            c.0
        }
    }

    fn layer(size: (u32, u32), x: u32, y: u32, color: [u8; 4], empty: bool) -> Layer {
        Layer {
            size,
            empty,
            patch: Patch {
                x,
                y,
                width: 40,
                height: 40,
                rgba: color.repeat(40 * 40),
            },
        }
    }

    fn overlay() -> HWND {
        // SAFETY: only looks for our own window.
        unsafe { FindWindowW(w!("KokshaOverlay"), None) }.unwrap_or_default()
    }

    /// What is really on the screen: the protection is lifted for a moment.
    fn seen(x: i32, y: i32) -> u32 {
        seen_as(x, y, |c| c == RED)
    }

    /// Looks until it is as wanted.
    fn seen_as(x: i32, y: i32, wanted: impl Fn(u32) -> bool) -> u32 {
        let mut got = 0;
        // The drawings window returns the protection by itself.
        for _ in 0..20 {
            // SAFETY: our own window.
            unsafe {
                let _ = SetWindowDisplayAffinity(overlay(), WDA_NONE);
            }
            std::thread::sleep(Duration::from_millis(20));
            got = pixel(x, y);
            if wanted(got) {
                break;
            }
        }
        got
    }

    /// Needs a real desktop, so it is run by hand: `cargo test overlay -- --ignored`.
    #[test]
    #[ignore = "draws on the screen"]
    fn drawings_are_over_the_active_window_and_not_captured() {
        const RED_PIXEL: [u8; 4] = [255, 0, 0, 255];
        // SAFETY: our own window with a system class.
        let hwnd = unsafe {
            let h = CreateWindowExW(
                Default::default(),
                w!("STATIC"),
                w!("shared"),
                WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                100,
                100,
                500,
                400,
                None,
                None,
                None,
                None,
            );
            let h = h.unwrap_or_default();
            let _ = SetForegroundWindow(h);
            h
        };
        wait(300);
        let target = Target::Window(hwnd.0 as isize);
        let r = input::windows::rect(&target).unwrap_or_default();
        let size = ((r.right - r.left) as u32, (r.bottom - r.top) as u32);
        let bare = (r.left + 170, r.top + 170);
        let before = pixel(bare.0, bare.1);
        assert!(show(target, layer(size, 100, 100, RED_PIXEL, false)));
        assert!(show(target, layer(size, 200, 200, RED_PIXEL, false)));
        wait(500);
        assert!(excluded());
        let (a, b) = ((r.left + 120, r.top + 120), (r.left + 220, r.top + 220));
        assert_ne!(pixel(a.0, a.1), RED, "got into the capture");
        assert_eq!(seen(a.0, a.1), RED, "the first part is not over the window");
        assert_eq!(
            seen(b.0, b.1),
            RED,
            "the second part is not over the window"
        );
        assert_eq!(seen(bare.0, bare.1), before, "nothing is drawn there");
        // Half of a black pixel over what is under it.
        assert!(show(target, layer(size, 150, 150, [0, 0, 0, 128], false)));
        wait(200);
        let is_half = |c: u32| (c & 0xff).abs_diff((before & 0xff) / 2) < 4;
        let half = seen_as(bare.0, bare.1, is_half);
        println!("== under the window {before:06x}, through a half {half:06x}");
        assert!(is_half(half));
        assert!(show(target, layer(size, 100, 100, [0; 4], false)));
        wait(200);
        assert_ne!(seen(a.0, a.1), RED, "erased");
        assert_eq!(seen(b.0, b.1), RED);
        // A small window of our own over everything (the stream preview) was used, then the shared
        // window again.
        // SAFETY: our own windows with a system class.
        let preview = unsafe {
            let h = CreateWindowExW(
                WS_EX_TOPMOST,
                w!("STATIC"),
                w!("preview"),
                WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                700,
                100,
                200,
                200,
                None,
                None,
                None,
                None,
            );
            let other = CreateWindowExW(
                Default::default(),
                w!("STATIC"),
                w!("other"),
                WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                100,
                100,
                500,
                400,
                None,
                None,
                None,
                None,
            );
            let other = other.unwrap_or_default();
            let _ = SetForegroundWindow(other);
            wait(300);
            assert_ne!(seen(b.0, b.1), RED, "over another window");
            let _ = DestroyWindow(other);
            let _ = SetForegroundWindow(hwnd);
            h.unwrap_or_default()
        };
        wait(300);
        assert_eq!(seen(b.0, b.1), RED, "lost under the active window");
        // SAFETY: our own window.
        let _ = unsafe { DestroyWindow(preview) };
        assert!(show(target, layer(size, 200, 200, [0; 4], true)));
        wait(200);
        // SAFETY: only asks about our own window.
        assert!(!unsafe { IsWindowVisible(overlay()) }.as_bool());
        hide();
    }
}
