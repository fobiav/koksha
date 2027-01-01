//! Options of WebRTC that the plugin does not give ("field trials"). WebRTC reads them once, when the
//! first call or the list of devices is opened, so they are set at the start of the app.
//!
//! Sound processing is an exception: the library builds it with an environment of its own, without
//! these options, so the echo canceller gets them separately ([`hand_to_sound`]).
//!
//! Only on the desktop: phones cancel the echo in hardware, and the rest is set by the plugin.

/// WebRTC silently ignores an unknown name: after an update of the plugin look for them in its
/// library.
#[cfg(any(windows, target_os = "linux"))]
const TRIALS: &str = concat!(
    // Until the echo canceller has studied the room, it takes the echo for as loud as the sound
    // itself: with headphones, where there is no echo, the own voice was cut by 25-30 dB for the
    // first seconds whenever somebody else was speaking. With these the echo is expected 10 dB
    // quieter, which is what speakers really give.
    "WebRTC-Aec3UseLowEarlyReflectionsDefaultGain/Enabled/",
    "WebRTC-Aec3UseLowLateReflectionsDefaultGain/Enabled/",
    // Understands within a second or two, not six, that there is no echo at all.
    "WebRTC-Aec3TransparentModeHmm/Enabled/",
    // A frame of a stream is shown as soon as it is decoded.
    "WebRTC-ForcePlayoutDelay/min_ms:0,max_ms:0/",
    // No packet of a picture waits longer than 10 ms before it is sent; the speed is the usual one.
    // Works only for pictures that are not marked as a screen: a camera and a screen that somebody
    // controls. A screen that is only watched is sent evenly, frame after frame.
    "WebRTC-Video-Pacing/factor:2.5,max_delay:10ms/",
    // The voice of a person may come in stereo; without this the two channels are made one.
    "WebRTC-Audio-OpusDecodeStereoByDefault/Enabled/",
    // One round trip less when connecting.
    "WebRTC-IceHandshakeDtls/Enabled/",
);

/// `portable::string` of libwebrtc (`base/portable.h`).
#[cfg(any(windows, target_os = "linux"))]
#[repr(C)]
pub struct PortableString {
    short: [u8; 48],
    long: *const u8,
    len: usize,
}

#[cfg(windows)]
impl PortableString {
    /// A string that owns no memory; `None`: too long for that.
    pub fn short(s: &str) -> Option<Self> {
        let mut short = [0; 48];
        // A zero ends it.
        short[..47]
            .get_mut(..s.len())?
            .copy_from_slice(s.as_bytes());
        Some(Self {
            short,
            long: std::ptr::null(),
            len: s.len(),
        })
    }
}

/// `RTCFieldTrials::InitFieldTrialsFromString(const string&)`.
#[cfg(any(windows, target_os = "linux"))]
type Init = unsafe extern "C" fn(*const PortableString) -> bool;

/// `LibWebRTC::CreateRTCPeerConnectionFactory()`: a counted reference comes by the address.
#[cfg(any(windows, target_os = "linux"))]
type Factory = unsafe extern "C" fn(*mut *mut std::ffi::c_void) -> *mut *mut std::ffi::c_void;

/// Functions of the libraries, `None` without the plugin (in tests). The signatures come from the
/// headers of the plugin.
#[cfg(windows)]
mod find {
    use std::ffi::c_void;

    use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
    use windows::core::{s, w};

    pub fn init() -> Option<super::Init> {
        let name =
            s!("?InitFieldTrialsFromString@RTCFieldTrials@libwebrtc@@SA_NAEBVstring@portable@@@Z");
        // SAFETY: the signature of the function.
        unsafe {
            let lib = GetModuleHandleW(w!("libwebrtc.dll")).ok()?;
            GetProcAddress(lib, name).map(|f| std::mem::transmute(f))
        }
    }

    pub fn factory() -> Option<super::Factory> {
        let name = s!(
            "?CreateRTCPeerConnectionFactory@LibWebRTC@libwebrtc@@SA?AV?$scoped_refptr@VRTCPeerConnectionFactory@libwebrtc@@@2@XZ"
        );
        // SAFETY: the signature of the function.
        unsafe {
            let lib = GetModuleHandleW(w!("libwebrtc.dll")).ok()?;
            GetProcAddress(lib, name).map(|f| std::mem::transmute(f))
        }
    }

    /// The sound processing of the plugin; the plugin starts WebRTC if it has not yet.
    pub fn sound() -> Option<*mut c_void> {
        // Lives as long as the plugin, which keeps a reference of its own.
        crate::plugin::audio_processing().map(|r| r.as_ptr())
    }
}

#[cfg(target_os = "linux")]
mod find {
    use std::ffi::{CStr, c_char, c_void};

    unsafe extern "C" {
        fn dlsym(library: *mut c_void, name: *const c_char) -> *mut c_void;
    }

    /// Searches in the libraries of the app (a null library).
    fn symbol(name: &CStr) -> Option<*mut c_void> {
        // SAFETY: the name ends with a zero.
        let found = unsafe { dlsym(std::ptr::null_mut(), name.as_ptr()) };
        (!found.is_null()).then_some(found)
    }

    pub fn init() -> Option<super::Init> {
        let f = symbol(
            c"_ZN9libwebrtc14RTCFieldTrials25InitFieldTrialsFromStringERKN8portable6stringE",
        );
        // SAFETY: the signature of the function.
        f.map(|f| unsafe { std::mem::transmute(f) })
    }

    pub fn factory() -> Option<super::Factory> {
        let f = symbol(c"_ZN9libwebrtc9LibWebRTC30CreateRTCPeerConnectionFactoryEv");
        // SAFETY: the signature of the function.
        f.map(|f| unsafe { std::mem::transmute(f) })
    }

    /// The sound processing of the plugin; the plugin starts WebRTC if it has not yet.
    pub fn sound() -> Option<*mut c_void> {
        type Shared = unsafe extern "C" fn() -> *mut c_void;
        type Getter = unsafe extern "C" fn(*mut *mut c_void, *mut c_void);
        let shared = symbol(c"flutter_webrtc_plugin_get_shared_instance")?;
        let mut out = std::ptr::null_mut();
        // SAFETY: `audio_processing()` is the first method in the table of the object. The counted
        // reference it returns is kept for good, like the plugin itself.
        unsafe {
            let plugin = std::mem::transmute::<*mut c_void, Shared>(shared)();
            if plugin.is_null() {
                return None;
            }
            (**plugin.cast::<*const Getter>())(&mut out, plugin);
        }
        (!out.is_null()).then_some(out)
    }
}

/// `RTCAudioProcessing` of the plugin: lives as long as the plugin does. Call from the interface
/// thread. `None` without the plugin (in tests).
#[cfg(any(windows, target_os = "linux"))]
pub(crate) fn sound_processing() -> Option<*mut std::ffi::c_void> {
    find::sound()
}

/// Without the plugin (in tests) does nothing.
pub fn set() {
    #[cfg(any(windows, target_os = "linux"))]
    if let Some(init) = find::init() {
        // The library copies a string by its address and length, a zero ends it to be sure.
        let text = std::ffi::CString::new(TRIALS).unwrap_or_default();
        let value = PortableString {
            short: [0; 48],
            long: text.as_ptr().cast(),
            len: text.as_bytes().len(),
        };
        // SAFETY: the string is only read, during the call.
        unsafe {
            init(&value);
        }
    }
}

/// Gives the options to the echo canceller: in the environment of the sound processing puts the
/// options of a new WebRTC factory, which has them, instead of its own empty ones. Works for the
/// next start of the microphone. `false`: did not work out, the echo canceller has usual options.
/// Call from the interface thread.
pub fn hand_to_sound() -> bool {
    #[cfg(any(windows, target_os = "linux"))]
    {
        static DONE: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
        *DONE.get_or_init(|| swap().is_some())
    }
    #[cfg(not(any(windows, target_os = "linux")))]
    false
}

/// `webrtc::Environment`: storage, options, clock, task queues, event log. The clock is one for the
/// whole program, by it both environments are recognised.
#[cfg(any(windows, target_os = "linux"))]
const ENVIRONMENT: usize = 5;

#[cfg(any(windows, target_os = "linux"))]
fn swap() -> Option<()> {
    let sound = find::sound()?;
    let mut factory = std::ptr::null_mut();
    // SAFETY: the signature of the function. The factory is not started, it only holds the options,
    // and is kept for good.
    unsafe {
        find::factory()?(&mut factory);
    }
    // `RTCAudioProcessingImpl`: a table, two adapters, `webrtc::AudioProcessing`.
    let processing = memory::read::<4>(sound as usize)?[3];
    // `AudioProcessingImpl`: a table and the environment.
    let own = memory::read::<{ 1 + ENVIRONMENT }>(processing)?;
    let options = matching(&own[1..], &memory::read::<20>(factory as usize)?)?;
    // Both are objects of the same library: their tables lie close to each other.
    let (old, new) = (
        memory::read::<1>(own[2])?[0],
        memory::read::<1>(options)?[0],
    );
    if old.abs_diff(new) > 64 << 20 {
        return None;
    }
    let place = (processing + 2 * size_of::<usize>()) as *const std::sync::atomic::AtomicUsize;
    // SAFETY: the address of the options inside a live object, checked above. The old options stay
    // alive in the storage of the environment.
    unsafe { &*place }.store(options, std::sync::atomic::Ordering::SeqCst);
    Some(())
}

/// The options of the only environment inside `factory` that shares the clock with `own`.
#[cfg(any(windows, target_os = "linux"))]
fn matching(own: &[usize], factory: &[usize]) -> Option<usize> {
    let mut found = factory
        .windows(ENVIRONMENT)
        .filter(|e| !own.contains(&0) && !e.contains(&0) && e[2] == own[2]);
    let one = found.next()?;
    (found.next().is_none() && one[1] != own[1]).then_some(one[1])
}

/// Reads memory without a crash if there is nothing at the address.
#[cfg(any(windows, target_os = "linux"))]
mod memory {
    pub fn read<const N: usize>(address: usize) -> Option<[usize; N]> {
        let mut words = [0usize; N];
        let bytes = N * size_of::<usize>();
        #[cfg(windows)]
        // SAFETY: the system checks the address, the buffer is `bytes` long.
        unsafe {
            use windows::Win32::System::Diagnostics::Debug::ReadProcessMemory;
            use windows::Win32::System::Threading::GetCurrentProcess;
            let (from, to) = (address as *const _, words.as_mut_ptr().cast());
            ReadProcessMemory(GetCurrentProcess(), from, to, bytes, None).ok()?;
        }
        #[cfg(target_os = "linux")]
        {
            use std::os::unix::fs::FileExt;
            // SAFETY: any bytes make numbers.
            let to =
                unsafe { std::slice::from_raw_parts_mut(words.as_mut_ptr().cast::<u8>(), bytes) };
            let own = std::fs::File::open("/proc/self/mem").ok()?;
            own.read_exact_at(to, address as u64).ok()?;
        }
        Some(words)
    }
}

#[cfg(all(test, any(windows, target_os = "linux")))]
mod tests {
    use super::*;

    #[test]
    fn the_environment_is_found_by_the_clock() {
        let own = [1, 2, 3, 4, 5];
        assert_eq!(matching(&own, &[9, 0, 0, 11, 12, 3, 14, 15, 7]), Some(12));
        assert_eq!(matching(&own, &[9, 0, 11, 12, 8, 14, 15, 7]), None);
        // Not an environment, two of them, an empty own one, the same options.
        assert_eq!(matching(&own, &[9, 0, 12, 3, 14, 15]), None);
        assert_eq!(matching(&own, &[1, 2, 3, 4, 3, 6, 7]), None);
        assert_eq!(matching(&[0; 5], &[0; 9]), None);
        assert_eq!(matching(&own, &[1, 2, 3, 4, 5]), None);
    }

    #[test]
    fn memory_is_read_without_a_crash() {
        let words = [7usize, 8];
        assert_eq!(memory::read::<2>(words.as_ptr() as usize), Some(words));
        assert_eq!(memory::read::<2>(8), None);
        assert!(!hand_to_sound(), "there is no plugin in tests");
    }
}
