//! A crash of native code leaves a line in the log of the app: what happened and in which library.
//! Without it such an app just disappears and nobody can tell why. The same goes for an app that
//! hangs while closing. Windows only.

/// Called before anything else: the start itself may crash.
#[cfg(not(windows))]
pub fn watch() {}

/// Writes to the log where the given thread stands.
#[cfg(not(windows))]
pub fn report_hang(_thread: u32) {}

/// The thread this is called from.
#[cfg(not(windows))]
pub fn thread_id() -> u32 {
    0
}

/// How much memory the app takes and how much is left, for the log; empty: unknown here.
#[cfg(not(windows))]
pub fn memory() -> String {
    String::new()
}

#[cfg(windows)]
pub use windows_only::{memory, report_hang, thread_id, watch};

#[cfg(windows)]
mod windows_only {
    use std::ffi::c_void;
    use std::fmt::Write as _;
    use std::io::Write as _;
    use std::sync::atomic::{AtomicBool, Ordering};

    use windows::Win32::Foundation::{CloseHandle, HMODULE, MAX_PATH};
    use windows::Win32::System::Diagnostics::Debug::{
        CONTEXT, CONTEXT_FULL_AMD64, EXCEPTION_POINTERS, GetThreadContext,
        RtlCaptureStackBackTrace, RtlLookupFunctionEntry, RtlVirtualUnwind,
        SetUnhandledExceptionFilter, UNW_FLAG_NHANDLER,
    };
    use windows::Win32::System::LibraryLoader::{
        GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
        GetModuleFileNameW, GetModuleHandleExW,
    };
    use windows::Win32::System::ProcessStatus::{GetProcessMemoryInfo, PROCESS_MEMORY_COUNTERS_EX};
    use windows::Win32::System::SystemInformation::{GlobalMemoryStatusEx, MEMORYSTATUSEX};
    use windows::Win32::System::Threading::{
        GetCurrentProcess, GetCurrentThreadId, OpenThread, ResumeThread, SuspendThread,
        THREAD_GET_CONTEXT, THREAD_SUSPEND_RESUME,
    };
    use windows::core::PCWSTR;

    use crate::update::local_time;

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
        let mut text = format!("{}  Crash: ", local_time());
        if let Some(r) = record {
            let _ = write!(
                text,
                "{:#x} at {}",
                r.ExceptionCode.0,
                place(r.ExceptionAddress)
            );
        }
        // The usual cause of a stop inside a library is memory that has run out.
        let _ = write!(text, ", {}", memory());
        let mut frames = [std::ptr::null_mut(); 40];
        // SAFETY: the buffer is ours, its length is known from the slice.
        let count = unsafe { RtlCaptureStackBackTrace(0, &mut frames, None) };
        log(text, &frames[..usize::from(count)]);
        CONTINUE_SEARCH
    }

    /// Adds the line and the calls below it to the log.
    fn log(mut text: String, frames: &[*mut c_void]) {
        for f in frames {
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
    }

    pub fn memory() -> String {
        let mut own = PROCESS_MEMORY_COUNTERS_EX {
            cb: size_of::<PROCESS_MEMORY_COUNTERS_EX>() as u32,
            ..Default::default()
        };
        let mut all = MEMORYSTATUSEX {
            dwLength: size_of::<MEMORYSTATUSEX>() as u32,
            ..Default::default()
        };
        // SAFETY: both places outlive the calls and have their size filled in; the first structure
        // is a longer form of the one in the signature.
        let known = unsafe {
            GetProcessMemoryInfo(GetCurrentProcess(), (&raw mut own).cast(), own.cb).is_ok()
                && GlobalMemoryStatusEx(&mut all).is_ok()
        };
        if !known {
            return String::new();
        }
        let mb = |bytes: u64| bytes / (1024 * 1024);
        format!(
            "memory {} MB, left {} of {} MB",
            mb(own.PrivateUsage as u64),
            mb(all.ullAvailPageFile),
            mb(all.ullTotalPageFile)
        )
    }

    pub fn thread_id() -> u32 {
        // SAFETY: only asks for a number.
        unsafe { GetCurrentThreadId() }
    }

    /// May itself wait forever for what the hung thread holds, so nothing should depend on it.
    pub fn report_hang(thread: u32) {
        let mut frames = [std::ptr::null_mut(); 40];
        let count = stack_of(thread, &mut frames);
        log(
            format!("{}  Closing hangs, the app is ended", local_time()),
            &frames[..count],
        );
    }

    /// The system wants the registers of a thread aligned.
    #[repr(align(16))]
    struct Registers(CONTEXT);

    /// Return addresses of a thread of this app. How many were found.
    fn stack_of(thread: u32, frames: &mut [*mut c_void]) -> usize {
        let mut count = 0;
        // SAFETY: the thread is stopped while its stack is read. Nothing is allocated meanwhile: it
        // may hold the lock of the heap.
        unsafe {
            let access = THREAD_GET_CONTEXT | THREAD_SUSPEND_RESUME;
            let Ok(handle) = OpenThread(access, false, thread) else {
                return 0;
            };
            let mut registers = Registers(CONTEXT {
                ContextFlags: CONTEXT_FULL_AMD64,
                ..Default::default()
            });
            let at = &mut registers.0;
            if SuspendThread(handle) != u32::MAX {
                if GetThreadContext(handle, at).is_ok() {
                    while count < frames.len() && at.Rip != 0 {
                        frames[count] = at.Rip as *mut c_void;
                        count += 1;
                        let mut base = 0;
                        let function = RtlLookupFunctionEntry(at.Rip, &mut base, None);
                        if function.is_null() {
                            // The very place of waiting has no record: it did not touch the stack,
                            // so the return address is on top.
                            if count > 1 || at.Rsp == 0 {
                                break;
                            }
                            at.Rip = *(at.Rsp as *const u64);
                            at.Rsp += 8;
                            continue;
                        }
                        let (mut data, mut frame) = (std::ptr::null_mut(), 0);
                        RtlVirtualUnwind(
                            UNW_FLAG_NHANDLER,
                            base,
                            at.Rip,
                            function,
                            at,
                            &mut data,
                            &mut frame,
                            None,
                        );
                    }
                }
                ResumeThread(handle);
            }
            let _ = CloseHandle(handle);
        }
        count
    }

    #[cfg(test)]
    mod tests {
        use super::*;

        #[test]
        fn the_stack_of_a_waiting_thread() {
            let (say, hear) = std::sync::mpsc::channel();
            std::thread::spawn(move || {
                say.send(thread_id()).expect("the test listens");
                std::thread::sleep(std::time::Duration::from_secs(30));
            });
            let thread = hear.recv().expect("the thread started");
            std::thread::sleep(std::time::Duration::from_millis(200));
            let mut frames = [std::ptr::null_mut(); 40];
            let count = stack_of(thread, &mut frames);
            let places: Vec<_> = frames[..count].iter().map(|f| place(*f)).collect();
            assert!(places.len() > 3, "{places:?}");
            assert!(places[0].starts_with("ntdll.dll+"), "{places:?}");
            // The way out of the libraries of the system to our own code.
            assert!(
                places.iter().any(|p| p.starts_with("koksha_core")),
                "{places:?}"
            );
        }
    }
}
