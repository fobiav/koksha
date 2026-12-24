//! Minimized windows for the sharing list: WebRTC passes them by, because there is nothing to
//! capture until they are opened. Windows only: other systems give no such list.

/// A minimized window of a program.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MinimizedWindow {
    /// The same `id` the window has in the list of WebRTC once it is open.
    pub id: String,
    pub title: String,
}

/// Minimized windows, except the own ones, in the order they were last used.
pub fn list() -> Vec<MinimizedWindow> {
    #[cfg(windows)]
    return imp::list();
    #[cfg(not(windows))]
    Vec::new()
}

/// Opens a minimized window the way a click on the taskbar does, without waiting for it.
pub fn open(id: &str) {
    #[cfg(windows)]
    imp::open(id);
    #[cfg(not(windows))]
    let _ = id;
}

#[cfg(windows)]
mod imp {
    use windows::Win32::Foundation::{HWND, LPARAM};
    use windows::Win32::Graphics::Dwm::{DWMWA_CLOAKED, DwmGetWindowAttribute};
    use windows::Win32::UI::WindowsAndMessaging::{
        EnumWindows, GW_OWNER, GWL_EXSTYLE, GetWindow, GetWindowLongPtrW, GetWindowTextW,
        GetWindowThreadProcessId, IsIconic, IsWindowVisible, SW_RESTORE, SetForegroundWindow,
        ShowWindowAsync, WS_EX_APPWINDOW, WS_EX_TOOLWINDOW,
    };
    use windows::core::BOOL;

    use super::MinimizedWindow;
    use crate::input::Target;

    pub fn list() -> Vec<MinimizedWindow> {
        let mut found: Vec<MinimizedWindow> = Vec::new();
        // SAFETY: the callback gets a pointer to `found`, which lives until the end of
        // `EnumWindows`.
        unsafe {
            let _ = EnumWindows(
                Some(collect),
                LPARAM(std::ptr::from_mut(&mut found) as isize),
            );
        }
        found
    }

    pub fn open(id: &str) {
        let Some(Target::Window(window)) = Target::parse(id, true) else {
            return;
        };
        let hwnd = HWND(window as *mut core::ffi::c_void);
        // SAFETY: plain requests to a window, a closed one is refused by the system.
        unsafe {
            if IsIconic(hwnd).as_bool() {
                let _ = ShowWindowAsync(hwnd, SW_RESTORE);
                let _ = SetForegroundWindow(hwnd);
            }
        }
    }

    unsafe extern "system" fn collect(hwnd: HWND, data: LPARAM) -> BOOL {
        // SAFETY: questions about a window; `data` is the `&mut Vec` from `list`.
        unsafe {
            if on_taskbar(hwnd) {
                let mut title = [0u16; 256];
                let len = GetWindowTextW(hwnd, &mut title).max(0) as usize;
                if len > 0 {
                    (*(data.0 as *mut Vec<MinimizedWindow>)).push(MinimizedWindow {
                        id: (hwnd.0 as isize).to_string(),
                        title: String::from_utf16_lossy(&title[..len]),
                    });
                }
            }
        }
        BOOL(1)
    }

    /// A minimized window of another program that has a button on the taskbar.
    ///
    /// # Safety Any handle will do.
    unsafe fn on_taskbar(hwnd: HWND) -> bool {
        unsafe {
            if !IsIconic(hwnd).as_bool() || !IsWindowVisible(hwnd).as_bool() {
                return false;
            }
            let mut pid = 0u32;
            GetWindowThreadProcessId(hwnd, Some(&mut pid));
            if pid == std::process::id() {
                return false;
            }
            let style = GetWindowLongPtrW(hwnd, GWL_EXSTYLE) as u32;
            let owned = GetWindow(hwnd, GW_OWNER).is_ok_and(|o| !o.is_invalid());
            if style & WS_EX_APPWINDOW.0 == 0 && (owned || style & WS_EX_TOOLWINDOW.0 != 0) {
                return false;
            }
            // Store programs that sleep in the background keep hidden windows.
            let mut cloaked = 0u32;
            let to = std::ptr::from_mut(&mut cloaked).cast();
            let _ = DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, to, size_of::<u32>() as u32);
            cloaked == 0
        }
    }
}
