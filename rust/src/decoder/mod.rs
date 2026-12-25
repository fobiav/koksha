//! Decoding of streams on the video card (Windows). The library of calls has decoders that work only
//! on the processor: FFmpeg for H.264 and libvpx for VP9. Both keep a table of functions, and the
//! function that takes a frame is replaced with ours: the frame goes to the decoder of the system,
//! which works on the card, and the picture is put into the memory that the library gives for it.
//! If the card cannot do it or fails, the frames go on to the usual decoder, which asks for a key
//! frame and shows the stream as before. Small pictures always go there: a video card has nothing to
//! win from them.
//!
//! [`header`] reads the size of a picture, [`table`] finds the tables, `card` is the decoder of the
//! system, `windows` is the replaced functions.

#[cfg(windows)]
mod card;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
mod header;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
mod table;
#[cfg(windows)]
mod windows;

/// Finds out, once, what the video card can decode, and connects it to the library of calls. Takes
/// up to a few seconds: not on the interface thread. Returns the names of the codecs.
pub fn hardware() -> Vec<String> {
    #[cfg(windows)]
    return windows::hardware();
    #[cfg(not(windows))]
    Vec::new()
}

/// Whether new streams go to the card; those that are shown now stay where they are.
pub fn allow(on: bool) {
    #[cfg(windows)]
    windows::allow(on);
    #[cfg(not(windows))]
    let _ = on;
}

/// What decodes the last big stream, for the journal. Empty: the card has never been used.
pub fn state() -> String {
    #[cfg(windows)]
    return windows::state();
    #[cfg(not(windows))]
    String::new()
}
