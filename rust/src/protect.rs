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

    use windows::Win32::Foundation::{HWND, LPARAM, POINT, WPARAM};
    use windows::Win32::UI::WindowsAndMessaging::{
        CreateIconFromResourceEx, DestroyIcon, EnumWindows, FLASHW_TIMERNOFG, FLASHW_TRAY,
        FLASHWINFO, FlashWindowEx, GA_ROOT, GetAncestor, GetClassNameW, GetCursorPos,
        GetWindowDisplayAffinity, GetWindowThreadProcessId, HICON, HTMAXBUTTON, ICON_BIG,
        ICON_SMALL, LR_DEFAULTCOLOR, SMTO_ABORTIFHUNG, SendMessageTimeoutW,
        SetWindowDisplayAffinity, WDA_EXCLUDEFROMCAPTURE, WDA_NONE, WM_NCHITTEST, WM_SETICON,
        WindowFromPoint,
    };
    use windows::core::BOOL;

    /// Class of the main window (`windows/runner/win32_window.cpp`).
    const MAIN_CLASS: &str = "FLUTTER_RUNNER_WIN32_WINDOW";

    fn class_of(hwnd: HWND) -> String {
        let mut name = [0u16; 64];
        // SAFETY: a plain question about a window, the buffer lives until the end of the call.
        let len = unsafe { GetClassNameW(hwnd, &mut name) }.max(0) as usize;
        String::from_utf16_lossy(&name[..len])
    }

    pub fn flash() {
        for hwnd in own_windows() {
            if class_of(hwnd) != MAIN_CLASS {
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
        /// The windows protected here. Others are never captured (notifications, panels) and stay so
        /// when the protection ends.
        static OURS: Mutex<Vec<isize>> = Mutex::new(Vec::new());
        let windows = own_windows();
        let mut ok = !windows.is_empty();
        let mut ours = OURS.lock().unwrap_or_else(PoisonError::into_inner);
        for hwnd in windows {
            let key = hwnd.0 as isize;
            let mut now = 0;
            // SAFETY: a window of our process, only a display property is read and changed.
            unsafe {
                let _ = GetWindowDisplayAffinity(hwnd, &mut now);
                if on && now == WDA_NONE.0 {
                    let done = SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE).is_ok();
                    ok &= done;
                    if done && !ours.contains(&key) {
                        ours.push(key);
                    }
                } else if !on && ours.contains(&key) {
                    ok &= SetWindowDisplayAffinity(hwnd, WDA_NONE).is_ok();
                }
            }
        }
        if !on {
            ours.clear();
        }
        ok
    }

    unsafe extern "system" fn collect(hwnd: HWND, data: LPARAM) -> BOOL {
        let mut pid = 0u32;
        // SAFETY: asks for the window owner; `data` is the `&mut Vec<HWND>` from `apply`.
        unsafe {
            GetWindowThreadProcessId(hwnd, Some(&mut pid));
            if pid == std::process::id() && class_of(hwnd) != "KokshaShadow" {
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

        use windows::core::w;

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

    pub fn over_maximize() -> bool {
        false
    }
}
