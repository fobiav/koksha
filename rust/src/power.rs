//! Keeping the app at full speed during a call. Windows 11 slows down the processes whose windows
//! are not in front (EcoQoS: slow cores, coarse timers). For a call this means a stream decoded too
//! late: the sharer takes the late frames for a bad network and lowers the speed and the size, and
//! it takes long to climb back. Browsers and other call programs ask for the same exception.

/// `true` during a call: the system does not slow the app down even when it is not in front.
/// `false` if the system did not take it (not Windows, or Windows before 10 1709, which does not
/// slow down either).
pub fn set_in_call(on: bool) -> bool {
    #[cfg(windows)]
    return imp::set(on);
    #[cfg(not(windows))]
    {
        let _ = on;
        false
    }
}

/// `true`: the screen does not turn off and the computer does not fall asleep by themselves. `false`
/// if the system did not take it (not Windows: there it is asked from the window, see
/// `lib/core/screen_awake.dart`).
pub fn keep_screen_on(on: bool) -> bool {
    #[cfg(windows)]
    return imp::keep_screen_on(on);
    #[cfg(not(windows))]
    {
        let _ = on;
        false
    }
}

/// How long nobody has touched the mouse or the keyboard, in any program, ms. `None`: unknown here.
pub fn untouched_ms() -> Option<u32> {
    #[cfg(windows)]
    return imp::untouched_ms();
    #[cfg(not(windows))]
    None
}

#[cfg(windows)]
mod imp {
    use std::sync::{Mutex, PoisonError};
    use windows::Win32::Foundation::HANDLE;
    use windows::Win32::System::Power::{
        POWER_REQUEST_TYPE, PowerClearRequest, PowerCreateRequest, PowerRequestDisplayRequired,
        PowerRequestSystemRequired, PowerSetRequest,
    };
    use windows::Win32::System::SystemInformation::GetTickCount;
    use windows::Win32::System::SystemServices::POWER_REQUEST_CONTEXT_VERSION;
    use windows::Win32::System::Threading::{
        GetCurrentProcess, POWER_REQUEST_CONTEXT_SIMPLE_STRING,
        PROCESS_POWER_THROTTLING_CURRENT_VERSION, PROCESS_POWER_THROTTLING_EXECUTION_SPEED,
        PROCESS_POWER_THROTTLING_IGNORE_TIMER_RESOLUTION, PROCESS_POWER_THROTTLING_STATE,
        ProcessPowerThrottling, REASON_CONTEXT, REASON_CONTEXT_0, SetProcessInformation,
    };
    use windows::Win32::UI::Input::KeyboardAndMouse::{GetLastInputInfo, LASTINPUTINFO};
    use windows::core::PWSTR;

    const WANTED: [POWER_REQUEST_TYPE; 2] =
        [PowerRequestDisplayRequired, PowerRequestSystemRequired];

    /// One request for the life of the app: unlike `SetThreadExecutionState` it does not depend on
    /// the thread.
    pub fn keep_screen_on(on: bool) -> bool {
        static REQUEST: Mutex<Option<isize>> = Mutex::new(None);
        let mut request = REQUEST.lock().unwrap_or_else(PoisonError::into_inner);
        if request.is_none() && on {
            // Seen in the list of `powercfg /requests`.
            let mut why: Vec<u16> = "A call in Koksha\0".encode_utf16().collect();
            let context = REASON_CONTEXT {
                Version: POWER_REQUEST_CONTEXT_VERSION,
                Flags: POWER_REQUEST_CONTEXT_SIMPLE_STRING,
                Reason: REASON_CONTEXT_0 {
                    SimpleReasonString: PWSTR(why.as_mut_ptr()),
                },
            };
            // SAFETY: the structure and the string live until the call returns.
            *request = unsafe { PowerCreateRequest(&raw const context) }
                .ok()
                .map(|h| h.0 as isize);
        }
        let Some(handle) = request.map(|h| HANDLE(h as *mut _)) else {
            return !on;
        };
        // SAFETY: the handle is ours and is never closed.
        WANTED.iter().all(|kind| unsafe {
            if on {
                PowerSetRequest(handle, *kind).is_ok()
            } else {
                PowerClearRequest(handle, *kind).is_ok()
            }
        })
    }

    pub fn untouched_ms() -> Option<u32> {
        let mut last = LASTINPUTINFO {
            cbSize: size_of::<LASTINPUTINFO>() as u32,
            dwTime: 0,
        };
        // SAFETY: only asks the system.
        unsafe {
            GetLastInputInfo(&raw mut last)
                .as_bool()
                .then(|| GetTickCount().wrapping_sub(last.dwTime))
        }
    }

    pub fn set(on: bool) -> bool {
        let both = PROCESS_POWER_THROTTLING_EXECUTION_SPEED
            | PROCESS_POWER_THROTTLING_IGNORE_TIMER_RESOLUTION;
        // Turned off: the system decides again, as for any program.
        let state = PROCESS_POWER_THROTTLING_STATE {
            Version: PROCESS_POWER_THROTTLING_CURRENT_VERSION,
            ControlMask: if on { both } else { 0 },
            StateMask: 0,
        };
        // SAFETY: the structure lives until the call returns, and its size is given.
        unsafe {
            SetProcessInformation(
                GetCurrentProcess(),
                ProcessPowerThrottling,
                (&raw const state).cast(),
                size_of::<PROCESS_POWER_THROTTLING_STATE>() as u32,
            )
        }
        .is_ok()
    }
}
