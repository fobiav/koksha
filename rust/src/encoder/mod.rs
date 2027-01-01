//! Encoding of the shared screen on the video card (Windows). The library of calls compresses video
//! only on the processor, and a moving picture in full size is too much for an ordinary laptop. The
//! library has H.264 from Cisco (OpenH264) and AV1 from AOMedia (libaom), and both are used through a
//! table of functions. The tables get functions of ours, and each picture goes to the encoder of the
//! card through Media Foundation: NVIDIA, AMD and Intel all give one. If there is none or it fails,
//! the same object goes on compressing on the processor, and nothing has to be connected anew.
//!
//! [`table`] finds the tables, [`stream`] and [`obu`] are everything about numbers and bytes, `card`
//! is the work with the system, `openh264` and `libaom` are the functions in the tables, `windows` is
//! what they have in common.

#[cfg(windows)]
mod card;
#[cfg(windows)]
mod libaom;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
mod obu;
#[cfg(windows)]
mod openh264;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
pub(crate) mod stream;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
pub(crate) mod table;
#[cfg(windows)]
pub(crate) mod windows;

/// Finds out, once, what the video card can encode, and connects it to the library of calls. The
/// first call tries the encoders and takes up to a few seconds: not on the interface thread. Returns
/// the names of the codecs; the others stay on the processor.
pub fn hardware() -> Vec<String> {
    #[cfg(windows)]
    return windows::hardware();
    #[cfg(not(windows))]
    Vec::new()
}

/// What compresses this codec now, for the journal: the encoder and the time of a frame, or why it
/// was given up. Empty: the card is not used.
pub fn state(codec: &str) -> String {
    #[cfg(windows)]
    return windows::state(codec);
    #[cfg(not(windows))]
    {
        let _ = codec;
        String::new()
    }
}
