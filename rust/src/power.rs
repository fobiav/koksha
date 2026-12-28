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

#[cfg(windows)]
mod imp {
    use windows::Win32::System::Threading::{
        GetCurrentProcess, PROCESS_POWER_THROTTLING_CURRENT_VERSION,
        PROCESS_POWER_THROTTLING_EXECUTION_SPEED, PROCESS_POWER_THROTTLING_IGNORE_TIMER_RESOLUTION,
        PROCESS_POWER_THROTTLING_STATE, ProcessPowerThrottling, SetProcessInformation,
    };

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
