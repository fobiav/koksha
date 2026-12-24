//! A crash of native code leaves a line in the log of the app: what happened and in which library.
//! Without it such an app just disappears and nobody can tell why. Windows only.

/// Called before anything else: the start itself may crash.
#[cfg(not(windows))]
pub fn watch() {}

#[cfg(windows)]
pub use windows_only::watch;

#[cfg(windows)]
mod windows_only {
    use std::ffi::c_void;
    use std::fmt::Write as _;
    use std::io::Write as _;
    use std::sync::atomic::{AtomicBool, Ordering};

    use windows::Win32::Foundation::{HMODULE, MAX_PATH};
    use windows::Win32::System::Diagnostics::Debug::{
        EXCEPTION_POINTERS, RtlCaptureStackBackTrace, SetUnhandledExceptionFilter,
    };
    use windows::Win32::System::LibraryLoader::{
        GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
        GetModuleFileNameW, GetModuleHandleExW,
    };
    use windows::core::PCWSTR;

    /// Let the system go on with the crash as usual.
    const CONTINUE_SEARCH: i32 = 0;

    /// The log of the app (`lib/core/log.dart`) in `%APPDATA%`: the folder is named after the company
    /// and the product in `windows/runner/Runner.rc`.
    const LOG: &str = r"space.koksha\koksha\koksha.log";

    pub fn watch() {
        // SAFETY: the function lives as long as the app.
        unsafe {
            SetUnhandledExceptionFilter(Some(on_crash));
        }
    }

    /// `library.dll+0x1234`.
    fn place(address: *const c_void) -> String {
        let mut module = HMODULE::default();
        let mut name = [0u16; MAX_PATH as usize];
        // SAFETY: only asks which library the address belongs to; the buffer is ours.
        let len = unsafe {
            let flags = GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS
                | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT;
            if GetModuleHandleExW(flags, PCWSTR(address.cast()), &mut module).is_err() {
                return format!("{address:p}");
            }
            GetModuleFileNameW(Some(module), &mut name)
        };
        // Only the name: the path has the name of the person.
        let path = String::from_utf16_lossy(&name[..len as usize]);
        let file = path.rsplit('\\').next().unwrap_or_default();
        let offset = (address as usize).wrapping_sub(module.0 as usize);
        format!("{file}+{offset:#x}")
    }

    unsafe extern "system" fn on_crash(info: *const EXCEPTION_POINTERS) -> i32 {
        static CRASHED: AtomicBool = AtomicBool::new(false);
        // A crash inside this very function.
        if CRASHED.swap(true, Ordering::SeqCst) {
            return CONTINUE_SEARCH;
        }
        // SAFETY: the system passes a valid record.
        let record = unsafe { info.as_ref().and_then(|i| i.ExceptionRecord.as_ref()) };
        let mut text = String::from("Crash: ");
        if let Some(r) = record {
            let _ = write!(
                text,
                "{:#x} at {}",
                r.ExceptionCode.0,
                place(r.ExceptionAddress)
            );
        }
        let mut frames = [std::ptr::null_mut(); 40];
        // SAFETY: the buffer is ours, its length is known from the slice.
        let count = unsafe { RtlCaptureStackBackTrace(0, &mut frames, None) };
        for f in &frames[..usize::from(count)] {
            let _ = write!(text, "\n  {}", place(*f));
        }
        text.push('\n');
        if let Some(folder) = std::env::var_os("APPDATA")
            && let Ok(mut file) = std::fs::OpenOptions::new()
                .append(true)
                .open(std::path::Path::new(&folder).join(LOG))
        {
            let _ = file.write_all(text.as_bytes());
        }
        CONTINUE_SEARCH
    }
}
