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

/// Gives the frame of a window to the compositor, though its content takes the whole window. Then
/// the shadow is the system one and keeps up with resizing, there is no gray line of Windows 10,
/// and the old window theme never shows up for a moment when the window loses the focus.
pub fn system_shadow(window: i64) {
    imp::system_shadow(window);
}

/// Flash the main window button until the window is looked at.
pub fn flash_window() {
    imp::flash();
}

#[cfg(windows)]
mod imp {
    use windows::Win32::Foundation::{HWND, LPARAM, POINT, WPARAM};
    use windows::Win32::Graphics::Dwm::{
        DWMNCRP_ENABLED, DWMWA_NCRENDERING_POLICY, DwmExtendFrameIntoClientArea,
        DwmSetWindowAttribute,
    };
    use windows::Win32::UI::Controls::MARGINS;
    use windows::Win32::UI::WindowsAndMessaging::{
        EnumWindows, FLASHW_TIMERNOFG, FLASHW_TRAY, FLASHWINFO, FlashWindowEx, GA_ROOT,
        GetAncestor, GetClassNameW, GetCursorPos, GetWindowThreadProcessId, HTMAXBUTTON,
        SMTO_ABORTIFHUNG, SendMessageTimeoutW, SetWindowDisplayAffinity, WDA_EXCLUDEFROMCAPTURE,
        WDA_NONE, WM_NCHITTEST, WindowFromPoint,
    };
    use windows::core::BOOL;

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
        // SAFETY: only the look of the window changes, the values live until the end of the
        // calls; a closed window is refused by the system.
        unsafe {
            let _ = DwmSetWindowAttribute(
                hwnd,
                DWMWA_NCRENDERING_POLICY,
                std::ptr::from_ref(&policy).cast(),
                size_of_val(&policy) as u32,
            );
            let _ = DwmExtendFrameIntoClientArea(hwnd, &margins);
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
