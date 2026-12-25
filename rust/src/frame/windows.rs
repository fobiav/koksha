use std::cell::{Cell, RefCell};

use windows::Win32::Foundation::{COLORREF, HANDLE, HWND, LPARAM, LRESULT, POINT, RECT, WPARAM};
use windows::Win32::Graphics::Dwm::{
    DWM_BB_BLURREGION, DWM_BB_ENABLE, DWM_BLURBEHIND, DWM_CLOAKED_APP, DWMNCRP_DISABLED,
    DWMNCRP_ENABLED, DWMNCRP_USEWINDOWSTYLE, DWMWA_CLOAK, DWMWA_CLOAKED, DWMWA_NCRENDERING_POLICY,
    DWMWA_TRANSITIONS_FORCEDISABLED, DWMWA_WINDOW_CORNER_PREFERENCE, DWMWCP_DONOTROUND,
    DWMWINDOWATTRIBUTE, DwmEnableBlurBehindWindow, DwmExtendFrameIntoClientArea,
    DwmGetWindowAttribute, DwmSetWindowAttribute,
};
use windows::Win32::Graphics::Gdi::{
    ClientToScreen, CreateRectRgn, CreateSolidBrush, DCX_CACHE, DCX_WINDOW, DeleteObject, FillRect,
    GdiFlush, GetDCEx, GetMonitorInfoW, GetWindowRgnBox, MONITOR_DEFAULTTONEAREST, MONITORINFO,
    MonitorFromRect, RDW_ALLCHILDREN, RDW_INVALIDATE, RDW_NOERASE, RGN_ERROR, RedrawWindow,
    ReleaseDC, ScreenToClient, SetWindowRgn,
};
use windows::Win32::System::SystemInformation::OSVERSIONINFOW;
use windows::Win32::UI::Controls::MARGINS;
use windows::Win32::UI::HiDpi::GetDpiForWindow;
use windows::Win32::UI::Shell::{
    ABE_BOTTOM, ABE_LEFT, ABE_RIGHT, ABE_TOP, ABM_GETAUTOHIDEBAREX, APPBARDATA, SHAppBarMessage,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CallWindowProcW, DefWindowProcW, GA_ROOT, GW_CHILD, GWL_STYLE, GWLP_WNDPROC, GetAncestor,
    GetClientRect, GetPropW, GetWindow, GetWindowLongPtrW, GetWindowRect, HTBOTTOM, HTBOTTOMLEFT,
    HTBOTTOMRIGHT, HTCAPTION, HTCLIENT, HTLEFT, HTNOWHERE, HTRIGHT, HTTOP, HTTOPLEFT, HTTOPRIGHT,
    HTTRANSPARENT, IsIconic, IsWindowVisible, IsZoomed, RemovePropW, SC_KEYMENU, SC_MOUSEMENU,
    SWP_FRAMECHANGED, SWP_NOACTIVATE, SWP_NOCOPYBITS, SWP_NOMOVE, SWP_NOOWNERZORDER, SWP_NOSIZE,
    SWP_NOZORDER, SendMessageW, SetPropW, SetWindowLongPtrW, SetWindowPos, WINDOWPOS,
    WM_DPICHANGED, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_NCACTIVATE, WM_NCCALCSIZE, WM_NCDESTROY,
    WM_NCHITTEST, WM_NCLBUTTONDOWN, WM_NCPAINT, WM_NCRBUTTONDOWN, WM_NCRBUTTONUP, WM_SETICON,
    WM_SETTEXT, WM_SHOWWINDOW, WM_SYSCOMMAND, WM_WINDOWPOSCHANGED, WM_WINDOWPOSCHANGING, WNDPROC,
    WS_CAPTION, WS_MAXIMIZEBOX, WS_MINIMIZEBOX, WS_POPUP, WS_SYSMENU, WS_THICKFRAME,
};
use windows::core::{BOOL, PCWSTR, w};

use super::shadow::{EDGE_OUTSIDE, Shadow};
use super::{Area, Place, edge};

/// Our [`Frame`] of a window.
const FRAME: PCWSTR = w!("KokshaFrame");
/// The procedure of the content window before [`content`].
const CONTENT_BEFORE: PCWSTR = w!("KokshaFrameContent");

/// `WM_NCUAHDRAWCAPTION` and `WM_NCUAHDRAWFRAME`: the old theme draws the frame.
const DRAW_CAPTION: u32 = 0xae;
const DRAW_FRAME: u32 = 0xaf;

/// `WM_MOUSELEAVE`, kept by the crate with the controls.
const MOUSE_LEAVE: u32 = 0x2a3;

/// Of an ordinary screen: the edge inside a window by which it is resized. A window with our shadow
/// is mostly resized by the shadow.
const EDGE: f64 = 8.0;
const EDGE_WITH_SHADOW: f64 = 3.0;

struct Frame {
    /// The procedure of the window before [`frame`].
    before: isize,
    /// The content takes the whole window; otherwise window_manager and the system have the frame.
    whole: bool,
    /// The shadow is ours (Windows 10).
    shadow: Option<Shadow>,
    titles: RefCell<Vec<(i64, Area)>>,
    /// Being taken over: the places of the content and of the window are moving.
    settling: Cell<bool>,
}

fn handle(window: i64) -> HWND {
    HWND(window as isize as *mut core::ffi::c_void)
}

fn frame_of(hwnd: HWND) -> Option<&'static Frame> {
    // SAFETY: the property is set by `own` to a `Frame` that lives until the window is destroyed.
    // Everything about a window happens on its thread, and nothing keeps the reference.
    unsafe { GetPropW(hwnd, FRAME).0.cast::<Frame>().as_ref() }
}

/// The compositor mixes what is drawn in the window with what is behind it once it is asked to blur
/// that; the area to blur is empty.
pub fn clear(window: i64) {
    let hwnd = handle(window);
    // The cards move in by themselves.
    flag(hwnd, DWMWA_TRANSITIONS_FORCEDISABLED, true);
    // SAFETY: as in `own`; the region is ours and lives until it is deleted here.
    unsafe {
        // Without the compositor's frame the system draws the old one, with a title and buttons,
        // whenever another window of the app comes to the front. A bare window has none at all.
        let framed = WS_CAPTION | WS_THICKFRAME | WS_SYSMENU | WS_MINIMIZEBOX | WS_MAXIMIZEBOX;
        let style = GetWindowLongPtrW(hwnd, GWL_STYLE) & !(framed.0 as isize);
        SetWindowLongPtrW(hwnd, GWL_STYLE, style | WS_POPUP.0 as isize);
        let _ = SetWindowPos(
            hwnd,
            None,
            0,
            0,
            0,
            0,
            SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE,
        );
        let nowhere = CreateRectRgn(0, 0, -1, -1);
        let blur = DWM_BLURBEHIND {
            dwFlags: DWM_BB_ENABLE | DWM_BB_BLURREGION,
            fEnable: true.into(),
            hRgnBlur: nowhere,
            ..Default::default()
        };
        let _ = DwmEnableBlurBehindWindow(hwnd, &blur);
        let _ = DeleteObject(nowhere.into());
        // The cards have shadows and corners of their own (the corners matter to Windows 11 only).
        let policy = DWMNCRP_DISABLED;
        let _ = DwmSetWindowAttribute(
            hwnd,
            DWMWA_NCRENDERING_POLICY,
            std::ptr::from_ref(&policy).cast(),
            size_of_val(&policy) as u32,
        );
        let corners = DWMWCP_DONOTROUND;
        let _ = DwmSetWindowAttribute(
            hwnd,
            DWMWA_WINDOW_CORNER_PREFERENCE,
            std::ptr::from_ref(&corners).cast(),
            size_of_val(&corners) as u32,
        );
    }
}

pub fn note(what: &str, hwnd: HWND) {
    use std::io::Write;
    let Ok(path) = std::env::var("KOKSHA_NOTE") else { return };
    let Ok(mut f) = std::fs::OpenOptions::new().append(true).create(true).open(path) else { return };
    let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_secs_f64();
    let r = area_of(hwnd);
    let seen = unsafe { IsWindowVisible(hwnd).as_bool() };
    let _ = writeln!(f, "{now:.3} {:x} {what} {},{} {}x{} visible {seen} cloaked {} style {:x}", hwnd.0 as usize & 0xffffff, r.left, r.top, r.right - r.left, r.bottom - r.top, cloaked(hwnd), style(hwnd));
}

fn variant() -> &'static str {
    static V: std::sync::OnceLock<String> = std::sync::OnceLock::new();
    V.get_or_init(|| std::env::var("KOKSHA_VARIANT").unwrap_or_default())
}

/// A cloaked window works as usual, only it is not on the screen.
pub fn cloak(window: i64) {
    let hwnd = handle(window);
    note("cloak", hwnd);
    if variant() != "0" {
        flag(hwnd, DWMWA_TRANSITIONS_FORCEDISABLED, true);
    }
    flag(hwnd, DWMWA_CLOAK, true);
    if let Some(frame) = frame_of(hwnd) {
        follow(hwnd, frame);
    }
}

/// Is the window kept off the screen by [`cloak`]?
fn cloaked(hwnd: HWND) -> bool {
    let mut why = 0u32;
    // SAFETY: a plain question about a window, the value lives until the end of the call.
    let asked = unsafe {
        DwmGetWindowAttribute(
            hwnd,
            DWMWA_CLOAKED,
            std::ptr::from_mut(&mut why).cast(),
            size_of_val(&why) as u32,
        )
    };
    asked.is_ok() && why & DWM_CLOAKED_APP != 0
}

/// What the system keeps of a new window is white until something is painted there, and it takes the
/// picture of the content only with a frame drawn after the window is seen.
pub fn reveal(window: i64, background: u32) {
    let hwnd = handle(window);
    note("reveal", hwnd);
    if !cloaked(hwnd) {
        return;
    }
    // SAFETY: a window of our process on this thread; everything taken here is given back.
    unsafe {
        let paper = GetDCEx(Some(hwnd), None, DCX_WINDOW | DCX_CACHE);
        if !paper.is_invalid() {
            let [_, r, g, b] = background.to_be_bytes();
            let paint = CreateSolidBrush(COLORREF(u32::from_le_bytes([r, g, b, 0])));
            let place = area_of(hwnd);
            let all = RECT {
                left: 0,
                top: 0,
                right: place.right - place.left,
                bottom: place.bottom - place.top,
            };
            FillRect(paper, &all, paint);
            let _ = DeleteObject(paint.into());
            ReleaseDC(Some(hwnd), paper);
            let _ = GdiFlush();
        }
        use windows::Win32::UI::WindowsAndMessaging::{GWL_EXSTYLE, LWA_ALPHA, SetLayeredWindowAttributes, WS_EX_LAYERED};
        if variant() == "c" {
            let _ = windows::Win32::Graphics::Dwm::DwmFlush();
            let _ = windows::Win32::Graphics::Dwm::DwmFlush();
        }
        if variant() == "b" {
            let ex = GetWindowLongPtrW(hwnd, GWL_EXSTYLE);
            SetWindowLongPtrW(hwnd, GWL_EXSTYLE, ex | WS_EX_LAYERED.0 as isize);
            let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 0, LWA_ALPHA);
        }
        flag(hwnd, DWMWA_CLOAK, false);
        if variant() == "b" {
            let _ = RedrawWindow(Some(hwnd), None, None, RDW_INVALIDATE | RDW_NOERASE | RDW_ALLCHILDREN);
            let _ = windows::Win32::Graphics::Dwm::DwmFlush();
            let _ = windows::Win32::Graphics::Dwm::DwmFlush();
            let _ = windows::Win32::Graphics::Dwm::DwmFlush();
            let _ = SetLayeredWindowAttributes(hwnd, COLORREF(0), 255, LWA_ALPHA);
        }
        note("uncloaked", hwnd);
        let _ = RedrawWindow(
            Some(hwnd),
            None,
            None,
            RDW_INVALIDATE | RDW_NOERASE | RDW_ALLCHILDREN,
        );
    }
    if let Some(frame) = frame_of(hwnd) {
        follow(hwnd, frame);
    }
}

fn flag(hwnd: HWND, what: DWMWINDOWATTRIBUTE, on: bool) {
    let on = BOOL::from(on);
    // SAFETY: a setting of our own window, a closed one is refused; the value lives during the call.
    unsafe {
        let _ = DwmSetWindowAttribute(
            hwnd,
            what,
            std::ptr::from_ref(&on).cast(),
            size_of_val(&on) as u32,
        );
    }
}

pub fn own(window: i64, whole: bool) {
    let hwnd = handle(window);
    note("own", hwnd);
    let old = before_windows_11();
    let whole = whole || old;
    // SAFETY: a window of our process on this thread; a closed one is refused by the system.
    unsafe {
        if whole {
            // With a region of its own (the round corners of the old theme) a window has no frame
            // from the compositor.
            let mut corners = RECT::default();
            if GetWindowRgnBox(hwnd, &mut corners) != RGN_ERROR {
                let _ = SetWindowRgn(hwnd, None, false);
            }
            // Our shadow: the compositor has nothing to draw. Its own one: a line of the frame under
            // the content is enough for it.
            let (policy, line) = if old {
                (DWMNCRP_USEWINDOWSTYLE, 0)
            } else {
                (DWMNCRP_ENABLED, 1)
            };
            let _ = DwmSetWindowAttribute(
                hwnd,
                DWMWA_NCRENDERING_POLICY,
                std::ptr::from_ref(&policy).cast(),
                size_of_val(&policy) as u32,
            );
            let margins = MARGINS {
                cyTopHeight: line,
                ..Default::default()
            };
            let _ = DwmExtendFrameIntoClientArea(hwnd, &margins);
        }
        if frame_of(hwnd).is_some() {
            return;
        }
        let before = GetWindowLongPtrW(hwnd, GWLP_WNDPROC);
        if before == 0 {
            return;
        }
        let place = content_on_screen(hwnd);
        let made = Box::into_raw(Box::new(Frame {
            before,
            whole,
            shadow: if old { Shadow::new(hwnd) } else { None },
            titles: RefCell::default(),
            settling: Cell::new(true),
        }));
        if SetPropW(hwnd, FRAME, Some(HANDLE(made.cast()))).is_err() {
            drop(Box::from_raw(made));
            return;
        }
        SetWindowLongPtrW(hwnd, GWLP_WNDPROC, frame as *const () as isize);
        if let Ok(child) = GetWindow(hwnd, GW_CHILD) {
            watch_content(child);
        }
        let keep = SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE;
        if whole {
            let _ = SetWindowPos(
                hwnd,
                None,
                0,
                0,
                0,
                0,
                keep | SWP_NOMOVE | SWP_NOSIZE | SWP_FRAMECHANGED,
            );
            // The content stays where it was: the window loses the invisible edges around it.
            if !IsZoomed(hwnd).as_bool() && !IsIconic(hwnd).as_bool() && !full_screen(hwnd) {
                let _ = SetWindowPos(
                    hwnd,
                    None,
                    place.left,
                    place.top,
                    place.right - place.left,
                    place.bottom - place.top,
                    keep,
                );
            }
        }
        note("owned", hwnd);
        if let Some(frame) = frame_of(hwnd) {
            frame.settling.set(false);
            follow(hwnd, frame);
        }
    }
}

pub fn title(window: i64, key: i64, area: Option<Area>) {
    let Some(frame) = frame_of(handle(window)) else {
        return;
    };
    let mut titles = frame.titles.borrow_mut();
    titles.retain(|(k, _)| *k != key);
    if let Some(area) = area {
        titles.push((key, area));
    }
}

/// The version the system really has, whatever it says to programs without a manifest for it.
fn before_windows_11() -> bool {
    #[link(name = "ntdll")]
    unsafe extern "system" {
        fn RtlGetVersion(info: *mut OSVERSIONINFOW) -> i32;
    }
    let mut info = OSVERSIONINFOW {
        dwOSVersionInfoSize: size_of::<OSVERSIONINFOW>() as u32,
        ..Default::default()
    };
    // SAFETY: `info` lives until the end of the call and has its size filled in.
    unsafe { RtlGetVersion(&mut info) };
    info.dwBuildNumber < 22000
}

/// The content window gives the title bar and the edges to the window under it.
unsafe fn watch_content(child: HWND) {
    unsafe {
        if !GetPropW(child, CONTENT_BEFORE).is_invalid() {
            return;
        }
        let before = GetWindowLongPtrW(child, GWLP_WNDPROC);
        let kept = HANDLE(before as *mut core::ffi::c_void);
        if before != 0 && SetPropW(child, CONTENT_BEFORE, Some(kept)).is_ok() {
            SetWindowLongPtrW(child, GWLP_WNDPROC, content as *const () as isize);
        }
    }
}

unsafe extern "system" fn content(
    hwnd: HWND,
    message: u32,
    wparam: WPARAM,
    lparam: LPARAM,
) -> LRESULT {
    unsafe {
        if message == WM_NCHITTEST {
            let root = GetAncestor(hwnd, GA_ROOT);
            if frame_of(root).is_some_and(|f| place_at(root, f, lparam).is_some()) {
                return LRESULT(HTTRANSPARENT as isize);
            }
        }
        let before = GetPropW(hwnd, CONTENT_BEFORE);
        if message == WM_NCDESTROY {
            let _ = RemovePropW(hwnd, CONTENT_BEFORE);
        }
        call(before.0 as isize, hwnd, message, wparam, lparam)
    }
}

unsafe fn call(before: isize, hwnd: HWND, message: u32, wparam: WPARAM, lparam: LPARAM) -> LRESULT {
    unsafe {
        if before == 0 {
            return DefWindowProcW(hwnd, message, wparam, lparam);
        }
        let before = std::mem::transmute::<isize, WNDPROC>(before);
        CallWindowProcW(before, hwnd, message, wparam, lparam)
    }
}

unsafe extern "system" fn frame(
    hwnd: HWND,
    message: u32,
    wparam: WPARAM,
    lparam: LPARAM,
) -> LRESULT {
    unsafe {
        let Some(frame) = frame_of(hwnd) else {
            return DefWindowProcW(hwnd, message, wparam, lparam);
        };
        let pass = || call(frame.before, hwnd, message, wparam, lparam);
        if matches!(message, 0x31f | 0x31e | 0x18 | 0x47 | 0x86 | 0x85 | 0x14 | 0x0f | 0x6 | 0x5 | 0x7d | 0xae | 0xaf | 0x2e0 | 0x0c | 0x83 | 0x31a | 0x320) {
            note(&format!("message {message:x} {:x}", wparam.0), hwnd);
        }
        match message {
            // Alt alone opens no menu, see `windows/runner/flutter_window.cpp`.
            WM_SYSCOMMAND if wparam.0 as u32 & 0xfff0 == SC_KEYMENU && lparam.0 == 0 => LRESULT(0),

            WM_NCCALCSIZE if frame.whole => {
                // The place of the window, both in the long and in the short form of the message.
                let area = &mut *(lparam.0 as *mut RECT);
                if IsZoomed(hwnd).as_bool() && !full_screen(hwnd) {
                    fit_maximized(area);
                }
                LRESULT(0)
            }
            // The system itself, past window_manager: it swallows these, the compositor then takes
            // the window for one that draws its frame itself and gives it to the old theme, which
            // paints over the content.
            WM_NCACTIVATE if frame.whole => DefWindowProcW(hwnd, message, wparam, LPARAM(-1)),
            WM_NCPAINT | WM_SETTEXT | WM_SETICON | DRAW_CAPTION | DRAW_FRAME if frame.whole => {
                DefWindowProcW(hwnd, message, wparam, lparam)
            }
            WM_WINDOWPOSCHANGING if frame.whole => {
                let copies = |lparam: LPARAM| {
                    (*(lparam.0 as *const WINDOWPOS)).flags.0 & SWP_NOCOPYBITS.0 == 0
                };
                let copied = copies(lparam);
                let result = pass();
                // window_manager has the whole window painted again at every step of a move.
                if copied && !copies(lparam) {
                    let place = &mut *(lparam.0 as *mut WINDOWPOS);
                    place.flags.0 &= !SWP_NOCOPYBITS.0;
                }
                result
            }

            WM_WINDOWPOSCHANGED => {
                // First the shadow: drawing the content in a new size takes a while.
                follow(hwnd, frame);
                pass()
            }
            WM_SHOWWINDOW | WM_DPICHANGED => {
                let result = pass();
                follow(hwnd, frame);
                result
            }

            WM_NCHITTEST => {
                let place = place_at(hwnd, frame, lparam);
                if let Some(place) = place
                    && place != Place::Title
                {
                    return hit(place);
                }
                // The "maximise" button is known to window_manager.
                let other = pass();
                match place {
                    Some(place) if other.0 == HTCLIENT as isize => hit(place),
                    _ => other,
                }
            }
            EDGE_OUTSIDE => {
                let (x, y) = point(lparam);
                match resizable(hwnd).then(|| edge(area_of(hwnd), x, y, reach(hwnd, EDGE))) {
                    Some(Some(place)) => hit(place),
                    _ => LRESULT(HTNOWHERE as isize),
                }
            }

            WM_NCLBUTTONDOWN if wparam.0 == HTCAPTION as usize => {
                // A stream is dragged by its content: there the press has been told already.
                if place_at(hwnd, frame, lparam) == Some(Place::Title) {
                    press_content(hwnd, lparam);
                }
                pass()
            }
            WM_NCRBUTTONDOWN if wparam.0 == HTCAPTION as usize => {
                press_content(hwnd, lparam);
                LRESULT(0)
            }
            WM_NCRBUTTONUP if wparam.0 == HTCAPTION as usize => SendMessageW(
                hwnd,
                WM_SYSCOMMAND,
                Some(WPARAM(SC_MOUSEMENU as usize)),
                Some(lparam),
            ),

            WM_NCDESTROY => {
                let before = frame.before;
                if let Ok(kept) = RemovePropW(hwnd, FRAME) {
                    drop(Box::from_raw(kept.0.cast::<Frame>()));
                }
                call(before, hwnd, message, wparam, lparam)
            }
            _ => pass(),
        }
    }
}

fn hit(place: Place) -> LRESULT {
    let code = match place {
        Place::Title => HTCAPTION,
        Place::Left => HTLEFT,
        Place::Right => HTRIGHT,
        Place::Top => HTTOP,
        Place::Bottom => HTBOTTOM,
        Place::TopLeft => HTTOPLEFT,
        Place::TopRight => HTTOPRIGHT,
        Place::BottomLeft => HTBOTTOMLEFT,
        Place::BottomRight => HTBOTTOMRIGHT,
    };
    LRESULT(code as isize)
}

/// The point of the screen in a message about the mouse.
fn point(lparam: LPARAM) -> (i32, i32) {
    let packed = lparam.0 as u32;
    (
        i32::from(packed as u16 as i16),
        i32::from((packed >> 16) as u16 as i16),
    )
}

/// The title bar or an edge at a point of the screen; `None`: the content.
fn place_at(hwnd: HWND, frame: &Frame, lparam: LPARAM) -> Option<Place> {
    let (x, y) = point(lparam);
    if frame.whole && resizable(hwnd) {
        let wide = if frame.shadow.is_some() {
            EDGE_WITH_SHADOW
        } else {
            EDGE
        };
        if let Some(place) = edge(area_of(hwnd), x, y, reach(hwnd, wide)) {
            return Some(place);
        }
    }
    if frame.titles.borrow().is_empty() {
        return None;
    }
    let mut at = POINT { x, y };
    // SAFETY: `at` lives until the end of the call.
    if !unsafe { ScreenToClient(hwnd, &mut at) }.as_bool() {
        return None;
    }
    let titles = frame.titles.borrow();
    let title = titles.iter().any(|(_, area)| area.has(at.x, at.y));
    title.then_some(Place::Title)
}

fn scale(hwnd: HWND) -> f64 {
    // SAFETY: a plain question about a window; 0 for a closed one.
    f64::from(unsafe { GetDpiForWindow(hwnd) }.max(96)) / 96.0
}

fn reach(hwnd: HWND, at_96: f64) -> i32 {
    (at_96 * scale(hwnd)).round() as i32
}

fn style(hwnd: HWND) -> u32 {
    // SAFETY: a plain question about a window.
    unsafe { GetWindowLongPtrW(hwnd, GWL_STYLE) as u32 }
}

fn resizable(hwnd: HWND) -> bool {
    // SAFETY: a plain question about a window.
    style(hwnd) & WS_THICKFRAME.0 != 0 && !unsafe { IsZoomed(hwnd) }.as_bool()
}

/// window_manager takes the title bar style off for the full screen.
fn full_screen(hwnd: HWND) -> bool {
    style(hwnd) & WS_CAPTION.0 != WS_CAPTION.0
}

fn area_of(hwnd: HWND) -> Area {
    let mut r = RECT::default();
    // SAFETY: a plain question about a window, `r` lives until the end of the call.
    let _ = unsafe { GetWindowRect(hwnd, &mut r) };
    Area {
        left: r.left,
        top: r.top,
        right: r.right,
        bottom: r.bottom,
    }
}

/// Our shadow goes where the window is now, or away when the window has none.
fn follow(hwnd: HWND, frame: &Frame) {
    let Some(shadow) = &frame.shadow else {
        return;
    };
    if frame.settling.get() {
        return;
    }
    // SAFETY: plain questions about a window.
    let seen = unsafe {
        IsWindowVisible(hwnd).as_bool() && !IsIconic(hwnd).as_bool() && !IsZoomed(hwnd).as_bool()
    };
    if seen && !cloaked(hwnd) && !full_screen(hwnd) {
        shadow.show(area_of(hwnd), scale(hwnd));
    } else {
        shadow.hide();
    }
}

/// The edges of a maximised window are beyond the screen; its content is not. A taskbar that hides
/// itself comes back only if a line of the screen is left to it.
unsafe fn fit_maximized(area: &mut RECT) {
    unsafe {
        let monitor = MonitorFromRect(area, MONITOR_DEFAULTTONEAREST);
        let mut info = MONITORINFO {
            cbSize: size_of::<MONITORINFO>() as u32,
            ..Default::default()
        };
        if !GetMonitorInfoW(monitor, &mut info).as_bool() {
            return;
        }
        *area = info.rcWork;
        let hides = |side: u32| {
            let mut bar = APPBARDATA {
                cbSize: size_of::<APPBARDATA>() as u32,
                uEdge: side,
                rc: info.rcMonitor,
                ..Default::default()
            };
            SHAppBarMessage(ABM_GETAUTOHIDEBAREX, &mut bar) != 0
        };
        if hides(ABE_BOTTOM) {
            area.bottom -= 1;
        } else if hides(ABE_TOP) {
            area.top += 1;
        } else if hides(ABE_LEFT) {
            area.left += 1;
        } else if hides(ABE_RIGHT) {
            area.right -= 1;
        }
    }
}

/// The system keeps a press on the title bar for itself. The content hears of it, for example to
/// close an open menu, and that the mouse has gone.
unsafe fn press_content(hwnd: HWND, lparam: LPARAM) {
    unsafe {
        let Ok(child) = GetWindow(hwnd, GW_CHILD) else {
            return;
        };
        let (x, y) = point(lparam);
        let mut at = POINT { x, y };
        let _ = ScreenToClient(child, &mut at);
        let at = LPARAM(((at.y as u32 & 0xffff) << 16 | (at.x as u32 & 0xffff)) as isize);
        const LEFT_BUTTON: usize = 1;
        SendMessageW(child, WM_LBUTTONDOWN, Some(WPARAM(LEFT_BUTTON)), Some(at));
        SendMessageW(child, WM_LBUTTONUP, None, Some(at));
        SendMessageW(child, MOUSE_LEAVE, None, None);
    }
}

fn content_on_screen(hwnd: HWND) -> RECT {
    let mut area = RECT::default();
    let mut corner = POINT::default();
    // SAFETY: plain questions about a window, the values live until the end of the calls.
    unsafe {
        let _ = GetClientRect(hwnd, &mut area);
        let _ = ClientToScreen(hwnd, &mut corner);
    }
    RECT {
        left: corner.x,
        top: corner.y,
        right: corner.x + area.right,
        bottom: corner.y + area.bottom,
    }
}
