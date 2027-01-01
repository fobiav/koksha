//! Whose window it is (Windows).

use windows::Win32::Foundation::{CloseHandle, HWND};
use windows::Win32::System::Threading::{
    OpenProcess, PROCESS_NAME_WIN32, PROCESS_QUERY_LIMITED_INFORMATION, QueryFullProcessImageNameW,
};
use windows::Win32::UI::WindowsAndMessaging::GetWindowThreadProcessId;
use windows::core::PWSTR;

/// The process of a window and the file of its program in lower case, without the folder; empty if
/// the system does not tell it.
pub fn of_window(hwnd: HWND) -> (u32, String) {
    let mut pid = 0;
    // SAFETY: only asks the system; the path buffer is ours, the handle is closed once.
    unsafe {
        GetWindowThreadProcessId(hwnd, Some(&mut pid));
        let Ok(process) = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid) else {
            return (pid, String::new());
        };
        let mut path = [0u16; 1024];
        let mut len = path.len() as u32;
        let got = QueryFullProcessImageNameW(
            process,
            PROCESS_NAME_WIN32,
            PWSTR(path.as_mut_ptr()),
            &mut len,
        );
        let _ = CloseHandle(process);
        if got.is_err() {
            return (pid, String::new());
        }
        let path = String::from_utf16_lossy(&path[..len as usize]).to_lowercase();
        (pid, path.rsplit('\\').next().unwrap_or_default().to_owned())
    }
}
