//! Protecting the app windows from screenshots and screen recording while a secret chat is open
//! (Windows: `SetWindowDisplayAffinity` with `WDA_EXCLUDEFROMCAPTURE`) and flashing the taskbar
//! button about new messages. Nothing on other systems.

/// Turn the protection of all app windows on or off. `false` if the system cannot do it.
pub fn set_capture_protection(on: bool) -> bool {
    imp::apply(on)
}

/// The mouse is over the "maximise" button drawn by the app: the window under it answers so to
/// the system.
pub fn over_maximize_button() -> bool {
    imp::over_maximize()
}

/// The content takes the whole window, but its frame stays with the compositor. Then the shadow is
/// the system one and keeps up with resizing and there is no gray line of Windows 10. The
/// compositor leaves the frame alone if it is told so or if the window does not pass the messages
/// about the frame on to the system; then the old window theme takes it over and paints itself over
/// the content whenever the focus changes.
pub fn system_shadow(window: i64) {
    imp::system_shadow(window);
}

/// Flash the main window button until the window is looked at.
pub fn flash_window() {
    imp::flash();
}

/// The icon of the windows on the taskbar; `None` for the usual one.
pub fn set_window_icon(large: Option<&[u8]>, small: Option<&[u8]>) {
    imp::set_window_icon([large, small]);
}

#[cfg(windows)]
mod imp {
    use std::sync::{Mutex, PoisonError};

    use windows::Win32::Foundation::{HANDLE, HWND, LPARAM, LRESULT, POINT, RECT, WPARAM};
    use windows::Win32::Graphics::Dwm::{
        DWMNCRP_ENABLED, DWMWA_NCRENDERING_POLICY, DwmExtendFrameIntoClientArea,
        DwmSetWindowAttribute,
    };
    use windows::Win32::Graphics::Gdi::{ClientToScreen, GetWindowRgnBox, RGN_ERROR, SetWindowRgn};
    use windows::Win32::UI::Controls::MARGINS;
    use windows::Win32::UI::WindowsAndMessaging::{
        CallWindowProcW, CreateIconFromResourceEx, DefWindowProcW, DestroyIcon, EnumWindows,
        FLASHW_TIMERNOFG, FLASHW_TRAY, FLASHWINFO, FlashWindowEx, GA_ROOT, GWLP_WNDPROC,
        GetAncestor, GetClassNameW, GetClientRect, GetCursorPos, GetPropW, GetWindowLongPtrW,
        GetWindowThreadProcessId, HICON, HTMAXBUTTON, ICON_BIG, ICON_SMALL, IsIconic, IsZoomed,
        LR_DEFAULTCOLOR, RemovePropW, SC_KEYMENU, SMTO_ABORTIFHUNG, SWP_FRAMECHANGED,
        SWP_NOACTIVATE, SWP_NOMOVE, SWP_NOOWNERZORDER, SWP_NOSIZE, SWP_NOZORDER,
        SendMessageTimeoutW, SetPropW, SetWindowDisplayAffinity, SetWindowLongPtrW, SetWindowPos,
        WDA_EXCLUDEFROMCAPTURE, WDA_NONE, WM_NCACTIVATE, WM_NCDESTROY, WM_NCHITTEST, WM_NCPAINT,
        WM_SETICON, WM_SETTEXT, WM_SYSCOMMAND, WNDPROC, WindowFromPoint,
    };
    use windows::core::{BOOL, PCWSTR, w};

    /// Class of the main window (`windows/runner/win32_window.cpp`).
    const MAIN_CLASS: &str = "FLUTTER_RUNNER_WIN32_WINDOW";

    pub fn flash() {
        for hwnd in own_windows() {
            let mut name = [0u16; 64];
            // SAFETY: a window of our process, the buffer lives until the end of the call.
            let len = unsafe { GetClassNameW(hwnd, &mut name) }.max(0) as usize;
            if String::from_utf16_lossy(&name[..len]) != MAIN_CLASS {
                continue;
            }
            let info = FLASHWINFO {
                cbSize: size_of::<FLASHWINFO>() as u32,
                hwnd,
                dwFlags: FLASHW_TRAY | FLASHW_TIMERNOFG,
                uCount: 0,
                dwTimeout: 0,
            };
            // SAFETY: `info` is filled in and lives until the end of the call.
            let _ = unsafe { FlashWindowEx(&info) };
        }
    }

    /// The large and the small one.
    pub fn set_window_icon(pictures: [Option<&[u8]>; 2]) {
        /// The icons in use: handles, freed when others take their place.
        static SHOWN: Mutex<[isize; 2]> = Mutex::new([0; 2]);
        let handles = pictures.map(|png| {
            png.and_then(|png| {
                // SAFETY: the bytes live until the end of the call; the system checks them itself.
                unsafe { CreateIconFromResourceEx(png, true, 0x0003_0000, 0, 0, LR_DEFAULTCOLOR) }
                    .ok()
            })
            .map_or(0, |i| i.0 as isize)
        });
        for hwnd in own_windows() {
            for (size, handle) in [ICON_BIG, ICON_SMALL].into_iter().zip(handles) {
                // SAFETY: a window of our process; without an icon it takes the one of its class.
                // A busy window is not waited for.
                unsafe {
                    SendMessageTimeoutW(
                        hwnd,
                        WM_SETICON,
                        WPARAM(size as usize),
                        LPARAM(handle),
                        SMTO_ABORTIFHUNG,
                        100,
                        None,
                    );
                }
            }
        }
        let mut shown = SHOWN.lock().unwrap_or_else(PoisonError::into_inner);
        for before in std::mem::replace(&mut *shown, handles) {
            if before != 0 {
                // SAFETY: made above, and no window has it any more.
                let _ = unsafe { DestroyIcon(HICON(before as *mut core::ffi::c_void)) };
            }
        }
    }

    pub fn system_shadow(window: i64) {
        let hwnd = HWND(window as isize as *mut core::ffi::c_void);
        let policy = DWMNCRP_ENABLED;
        // One line of the frame is enough for the shadow, the content covers it.
        let margins = MARGINS {
            cyTopHeight: 1,
            ..Default::default()
        };
        let keep = SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE;
        // SAFETY: only the look and the size of a window change, the values live until the end of
        // the calls; a closed window is refused by the system.
        unsafe {
            pass_frame(hwnd);
            // The corners of the old theme: with a region of its own a window has no system frame.
            let mut corners = RECT::default();
            if GetWindowRgnBox(hwnd, &mut corners) != RGN_ERROR {
                let _ = SetWindowRgn(hwnd, None, false);
            }
            let _ = DwmSetWindowAttribute(
                hwnd,
                DWMWA_NCRENDERING_POLICY,
                std::ptr::from_ref(&policy).cast(),
                size_of_val(&policy) as u32,
            );
            let _ = DwmExtendFrameIntoClientArea(hwnd, &margins);
            if !GetPropW(hwnd, CONTENT_ONLY).is_invalid() {
                return;
            }
            let before = client_on_screen(hwnd);
            if SetPropW(hwnd, CONTENT_ONLY, Some(HANDLE(std::ptr::dangling_mut()))).is_err() {
                return;
            }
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
            if IsZoomed(hwnd).as_bool() || IsIconic(hwnd).as_bool() {
                return;
            }
            let _ = SetWindowPos(
                hwnd,
                None,
                before.left,
                before.top,
                before.right - before.left,
                before.bottom - before.top,
                keep,
            );
        }
    }

    /// `WM_NCUAHDRAWCAPTION` and `WM_NCUAHDRAWFRAME`: the old theme draws the frame.
    const DRAW_CAPTION: u32 = 0xae;
    const DRAW_FRAME: u32 = 0xaf;

    /// The procedure of the window before [`frame`].
    const BEFORE: PCWSTR = w!("KokshaFrameBefore");

    /// window_manager swallows the messages about the frame of such a window, and the compositor
    /// takes it for a window that draws its frame itself. Here they go straight to the system.
    unsafe fn pass_frame(hwnd: HWND) {
        unsafe {
            if !GetPropW(hwnd, BEFORE).is_invalid() {
                return;
            }
            let before = GetWindowLongPtrW(hwnd, GWLP_WNDPROC);
            if before != 0
                && SetPropW(hwnd, BEFORE, Some(HANDLE(before as *mut core::ffi::c_void))).is_ok()
            {
                SetWindowLongPtrW(hwnd, GWLP_WNDPROC, frame as *const () as isize);
            }
        }
    }

    unsafe extern "system" fn frame(
        hwnd: HWND,
        message: u32,
        wparam: WPARAM,
        lparam: LPARAM,
    ) -> LRESULT {
        unsafe {
            // Alt alone opens no menu, see `windows/runner/flutter_window.cpp`.
            if message == WM_SYSCOMMAND && wparam.0 as u32 & 0xfff0 == SC_KEYMENU && lparam.0 == 0 {
                return LRESULT(0);
            }
            let ours = matches!(
                message,
                WM_NCPAINT | WM_NCACTIVATE | WM_SETTEXT | WM_SETICON | DRAW_CAPTION | DRAW_FRAME
            );
            if ours && !GetPropW(hwnd, CONTENT_ONLY).is_invalid() {
                return DefWindowProcW(hwnd, message, wparam, lparam);
            }
            let before = GetPropW(hwnd, BEFORE);
            if before.is_invalid() {
                return DefWindowProcW(hwnd, message, wparam, lparam);
            }
            if message == WM_NCDESTROY {
                let _ = RemovePropW(hwnd, BEFORE);
            }
            CallWindowProcW(
                std::mem::transmute::<*mut core::ffi::c_void, WNDPROC>(before.0),
                hwnd,
                message,
                wparam,
                lparam,
            )
        }
    }

    /// The mark by which window_manager gives the whole window to the content and finds the edges
    /// for resizing inside it (`kFramelessClientProperty`). Its own way to it, "no shadow", takes
    /// the frame away from the compositor.
    const CONTENT_ONLY: PCWSTR = w!("NativeAPIFramelessClient");

    fn client_on_screen(hwnd: HWND) -> RECT {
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

    pub fn over_maximize() -> bool {
        let mut at = POINT::default();
        // SAFETY: `at` lives until the end of the call.
        if unsafe { GetCursorPos(&mut at) }.is_err() {
            return false;
        }
        // SAFETY: plain questions about a window; the handle may be empty or already closed.
        let root = unsafe { GetAncestor(WindowFromPoint(at), GA_ROOT) };
        if !own_windows().contains(&root) {
            return false;
        }
        let point = ((at.y as u32 & 0xffff) << 16) | (at.x as u32 & 0xffff);
        let mut hit = 0;
        // SAFETY: the window is ours, `hit` lives until the end of the call; a busy window is
        // not waited for.
        let answered = unsafe {
            SendMessageTimeoutW(
                root,
                WM_NCHITTEST,
                WPARAM(0),
                LPARAM(point as i32 as isize),
                SMTO_ABORTIFHUNG,
                30,
                Some(&mut hit),
            )
        };
        answered.0 != 0 && hit == HTMAXBUTTON as usize
    }

    fn own_windows() -> Vec<HWND> {
        let mut windows: Vec<HWND> = Vec::new();
        // SAFETY: the callback gets a pointer to `windows`, which lives until the end of
        // `EnumWindows`.
        unsafe {
            let _ = EnumWindows(
                Some(collect),
                LPARAM(std::ptr::from_mut(&mut windows) as isize),
            );
        }
        windows
    }

    pub fn apply(on: bool) -> bool {
        let windows = own_windows();
        let affinity = if on { WDA_EXCLUDEFROMCAPTURE } else { WDA_NONE };
        let mut ok = !windows.is_empty();
        for hwnd in windows {
            // SAFETY: a window of our process, only a display property is changed.
            ok &= unsafe { SetWindowDisplayAffinity(hwnd, affinity) }.is_ok();
        }
        ok
    }

    unsafe extern "system" fn collect(hwnd: HWND, data: LPARAM) -> BOOL {
        let mut pid = 0u32;
        // SAFETY: asks for the window owner; `data` is the `&mut Vec<HWND>` from `apply`.
        unsafe {
            GetWindowThreadProcessId(hwnd, Some(&mut pid));
            if pid == std::process::id() {
                let list = &mut *(data.0 as *mut Vec<HWND>);
                list.push(hwnd);
            }
        }
        BOOL(1)
    }

    #[cfg(test)]
    mod tests {
        use windows::Win32::UI::WindowsAndMessaging::{
            CreateWindowExW, DestroyWindow, SendMessageW, WINDOW_EX_STYLE, WM_GETICON, WS_POPUP,
        };

        use super::*;

        #[test]
        fn windows_take_the_icon_and_give_it_back() {
            let png = include_bytes!("../../assets/tray/tray_64.png");
            // SAFETY: a hidden window of a system class, destroyed at the end of the test.
            unsafe {
                let hwnd = CreateWindowExW(
                    WINDOW_EX_STYLE(0),
                    w!("STATIC"),
                    w!("test"),
                    WS_POPUP,
                    0,
                    0,
                    10,
                    10,
                    None,
                    None,
                    None,
                    None,
                )
                .expect("a window");
                let icon =
                    |size: u32| SendMessageW(hwnd, WM_GETICON, Some(WPARAM(size as usize)), None).0;
                set_window_icon([Some(png); 2]);
                assert!(icon(ICON_BIG) != 0 && icon(ICON_SMALL) != 0);
                set_window_icon([None; 2]);
                assert_eq!((icon(ICON_BIG), icon(ICON_SMALL)), (0, 0));
                DestroyWindow(hwnd).expect("ours");
            }
        }
    }
}

#[cfg(not(windows))]
mod imp {
    pub fn apply(_on: bool) -> bool {
        false
    }

    pub fn flash() {}

    pub fn set_window_icon(_pictures: [Option<&[u8]>; 2]) {}

    pub fn system_shadow(_window: i64) {}

    pub fn over_maximize() -> bool {
        false
    }
}
