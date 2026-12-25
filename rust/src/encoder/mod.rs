//! Encoding of the shared screen on the video card (Windows). The library of calls compresses video
//! only on the processor, and a moving picture in full size is too much for an ordinary laptop. The
//! library has H.264 from Cisco (OpenH264), whose objects are used through a table of methods. The
//! table gets our methods, and each frame goes to the encoder of the card through Media Foundation:
//! NVIDIA, AMD and Intel all give one. If there is none or it fails, the same object goes on
//! compressing on the processor, and nothing has to be connected anew.
//!
//! [`table`] finds the methods, [`stream`] is everything about numbers and bytes, `windows` is the
//! work with the system.

#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
pub(crate) mod stream;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
pub(crate) mod table;
#[cfg(windows)]
mod windows;

/// Finds out, once, which encoder of a video card works here, and connects it to the library of
/// calls. The first call tries the encoder and takes up to a few seconds: not on the interface
/// thread. `None`: H.264 stays on the processor.
pub fn hardware() -> Option<String> {
    #[cfg(windows)]
    return windows::hardware();
    #[cfg(not(windows))]
    None
}

/// What compresses H.264 now, for the journal: the encoder and the time of a frame, or why it was
/// given up. Empty: the card is not used.
pub fn state() -> String {
    #[cfg(windows)]
    return windows::state();
    #[cfg(not(windows))]
    String::new()
}
