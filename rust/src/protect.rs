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
/// the system one and keeps up with resizing and there is no gray line of Windows 10. Once the
/// compositor is told to leave the frame alone, the old window theme takes it over and paints
/// itself over the content whenever the focus changes; it does not let go of the window later, so
/// the frame is never given away, not even for a moment.
pub fn system_shadow(window: i64) {
    imp::system_shadow(window);
}

/// Flash the main window button until the window is looked at.
pub fn flash_window() {
    imp::flash();
}

#[cfg(windows)]
mod imp {
    use windows::Win32::Foundation::{HANDLE, HWND, LPARAM, POINT, RECT, WPARAM};
    use windows::Win32::Graphics::Dwm::{
        DWMNCRP_ENABLED, DWMWA_NCRENDERING_POLICY, DwmExtendFrameIntoClientArea,
        DwmSetWindowAttribute,
    };
    use windows::Win32::Graphics::Gdi::ClientToScreen;
    use windows::Win32::UI::Controls::MARGINS;
    use windows::Win32::UI::WindowsAndMessaging::{
        EnumWindows, FLASHW_TIMERNOFG, FLASHW_TRAY, FLASHWINFO, FlashWindowEx, GA_ROOT,
        GetAncestor, GetClassNameW, GetClientRect, GetCursorPos, GetPropW,
        GetWindowThreadProcessId, HTMAXBUTTON, IsIconic, IsZoomed, SMTO_ABORTIFHUNG,
        SWP_FRAMECHANGED, SWP_NOACTIVATE, SWP_NOMOVE, SWP_NOOWNERZORDER, SWP_NOSIZE, SWP_NOZORDER,
        SendMessageTimeoutW, SetPropW, SetWindowDisplayAffinity, SetWindowPos,
        WDA_EXCLUDEFROMCAPTURE, WDA_NONE, WM_NCHITTEST, WindowFromPoint,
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
}

#[cfg(not(windows))]
mod imp {
    pub fn apply(_on: bool) -> bool {
        false
    }

    pub fn flash() {}

    pub fn system_shadow(_window: i64) {}

    pub fn over_maximize() -> bool {
        false
    }
}
