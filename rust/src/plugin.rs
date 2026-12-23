//! Objects of the `flutter_webrtc` plugin from Rust (Windows). The plugin gives its object to other
//! plugins through the function `FlutterWebRTCPluginSharedInstance`, and the needed methods are
//! virtual, so they are called through the table. Method numbers come from the headers of
//! `flutter_webrtc` 1.7.0 (`flutter_webrtc_base.h`, `rtc_*.h`, `base/refcount.h`); when the plugin
//! version changes they must be checked, `test/mic_test.dart` reminds of it.

use std::ffi::c_void;
use std::ptr;

use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
use windows::core::{s, w};

/// Method number `slot` from the table of a C++ object.
///
/// # Safety `object` is a live object with a table no shorter than `slot + 1`, `F` is a function
/// pointer with the signature of this method.
pub unsafe fn method<F: Copy>(object: *mut c_void, slot: usize) -> F {
    unsafe {
        let table = *object.cast::<*const *const c_void>();
        ptr::read(table.add(slot).cast::<F>())
    }
}

/// The plugin object (`FlutterWebRTCBase`); lives while the Flutter engine lives.
fn instance() -> Option<*mut c_void> {
    type SharedInstance = unsafe extern "system" fn() -> *mut c_void;
    // SAFETY: a function without parameters, the signature comes from the plugin header.
    unsafe {
        let plugin = GetModuleHandleW(w!("flutter_webrtc_plugin.dll")).ok()?;
        let shared = GetProcAddress(plugin, s!("FlutterWebRTCPluginSharedInstance"))?;
        let shared: SharedInstance = std::mem::transmute(shared);
        let instance = shared();
        (!instance.is_null()).then_some(instance)
    }
}

/// A counted reference to a WebRTC object (`scoped_refptr`).
pub struct Ref(*mut c_void);

// SAFETY: the reference counter of WebRTC objects is atomic, and WebRTC itself moves the methods we
// call to its threads.
unsafe impl Send for Ref {}

impl Ref {
    /// Takes over an already counted reference.
    ///
    /// # Safety `object` is a `RefCountInterface` or a null pointer.
    pub unsafe fn from_raw(object: *mut c_void) -> Option<Self> {
        (!object.is_null()).then_some(Self(object))
    }

    pub fn as_ptr(&self) -> *mut c_void {
        self.0
    }
}

impl Drop for Ref {
    fn drop(&mut self) {
        type Release = unsafe extern "system" fn(*mut c_void) -> i32;
        // SAFETY: Release is the second method of `RefCountInterface`.
        unsafe {
            method::<Release>(self.0, 1)(self.0);
        }
    }
}

/// Returns a `scoped_refptr`: the pointer is written to the address in the second parameter.
type Getter = unsafe extern "system" fn(*mut c_void, *mut *mut c_void) -> *mut c_void;

/// Microphone sound processing (`RTCAudioProcessing`).
pub fn audio_processing() -> Option<Ref> {
    let base = instance()?;
    let mut out = ptr::null_mut();
    // SAFETY: `audio_processing()` is the first virtual method of the object.
    unsafe {
        method::<Getter>(base, 0)(base, &mut out);
        Ref::from_raw(out)
    }
}

/// `std::string` in 64-bit Visual C++ builds: a short string lies inside, a long one by a pointer.
#[repr(C)]
struct CppString {
    data: [u8; 16],
    len: usize,
    capacity: usize,
}

impl CppString {
    /// A read-only string; `s` must outlive the result.
    fn borrowed(s: &str) -> Self {
        let mut data = [0u8; 16];
        if s.len() < 16 {
            data[..s.len()].copy_from_slice(s.as_bytes());
            return Self {
                data,
                len: s.len(),
                capacity: 15,
            };
        }
        data[..8].copy_from_slice(&(s.as_ptr() as usize).to_ne_bytes());
        Self {
            data,
            len: s.len(),
            capacity: s.len(),
        }
    }
}

/// A call track (own or someone's) by its `id`. Call from the interface thread.
pub fn track(id: &str) -> Option<Ref> {
    type Find =
        unsafe extern "system" fn(*mut c_void, *mut *mut c_void, *const CppString) -> *mut c_void;
    let base = instance()?;
    let name = CppString::borrowed(id);
    let mut out = ptr::null_mut();
    // SAFETY: `MediaTrackForId` is the second virtual method; it only reads the string, which lives
    // until the end of the call.
    unsafe {
        method::<Find>(base, 1)(base, &mut out, &name);
        Ref::from_raw(out)
    }
}
