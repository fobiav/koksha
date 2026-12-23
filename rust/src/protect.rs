//! Protecting the app windows from screenshots and screen recording while a secret chat is open
//! (Windows: `SetWindowDisplayAffinity` with `WDA_EXCLUDEFROMCAPTURE`) and flashing the taskbar
//! button about new messages. Nothing on other systems.

/// Turn the protection of all app windows on or off. `false` if the system cannot do it.
pub fn set_capture_protection(on: bool) -> bool {
    imp::apply(on)
}

/// Flash the main window button until the window is looked at.
pub fn flash_window() {
    imp::flash();
}

#[cfg(windows)]
mod imp {
    use windows::Win32::Foundation::{HWND, LPARAM};
    use windows::Win32::UI::WindowsAndMessaging::{
        EnumWindows, FLASHW_TIMERNOFG, FLASHW_TRAY, FLASHWINFO, FlashWindowEx, GetClassNameW,
        GetWindowThreadProcessId, SetWindowDisplayAffinity, WDA_EXCLUDEFROMCAPTURE, WDA_NONE,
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
}
