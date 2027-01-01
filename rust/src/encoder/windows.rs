//! What the stand-ins for the encoders of the library have in common: which encoder of the card
//! works for a codec, what it does now, and the library itself.

use std::ffi::c_void;
use std::sync::{Mutex, MutexGuard, OnceLock};

use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Memory::{PAGE_PROTECTION_FLAGS, PAGE_READWRITE, VirtualProtect};
use windows::core::w;

use super::card::{Codec, choose};
use super::stream::Plane;
use super::{libaom, openh264};

/// After so many failures the card is not used until the next start of the app.
const FAILURES: u32 = 3;
/// Smaller pictures cost the processor nothing.
const SMALL: u32 = 640 * 360;

pub fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// One codec on the card. Each has its own failures: trouble with one leaves the other alone.
pub struct OnCard {
    codec: Codec,
    /// The encoder that works here.
    name: OnceLock<Option<String>>,
    state: Mutex<State>,
}

struct State {
    text: String,
    failures: u32,
}

pub static H264: OnCard = OnCard::new(Codec::H264);
pub static AV1: OnCard = OnCard::new(Codec::Av1);

impl OnCard {
    const fn new(codec: Codec) -> Self {
        Self {
            codec,
            name: OnceLock::new(),
            state: Mutex::new(State {
                text: String::new(),
                failures: 0,
            }),
        }
    }

    fn open(&self, connect: fn() -> Result<(), String>) -> Option<&str> {
        self.name.get_or_init(|| {
            match choose(self.codec).and_then(|name| connect().map(|()| name)) {
                Ok(name) => {
                    self.say(format!("{name}, ready"));
                    Some(name)
                }
                Err(e) => {
                    self.say(format!("on the processor: {e}"));
                    None
                }
            }
        });
        self.name()
    }

    /// The encoder for the next stream. Nothing is tried here: it could take seconds.
    pub fn name(&self) -> Option<&str> {
        let working = lock(&self.state).failures < FAILURES;
        self.name.get()?.as_deref().filter(|_| working)
    }

    /// The same for a picture of this size.
    pub fn name_for(&self, width: u32, height: u32) -> Option<&str> {
        let even = width.is_multiple_of(2) && height.is_multiple_of(2);
        self.name()
            .filter(|_| even && width.saturating_mul(height) >= SMALL)
    }

    fn say(&self, text: String) {
        lock(&self.state).text = text;
    }

    /// Milliseconds for a frame.
    pub fn works(&self, spent: f64) {
        if let Some(name) = self.name() {
            self.say(format!("{name}, {spent:.1} ms"));
        }
    }

    pub fn give_up(&self, what: &str) {
        let mut state = lock(&self.state);
        state.failures += 1;
        state.text = format!("on the processor: the card {what}");
    }
}

pub fn hardware() -> Vec<String> {
    [
        H264.open(openh264::connect).map(|_| H264.codec),
        AV1.open(libaom::connect).map(|_| AV1.codec),
    ]
    .into_iter()
    .flatten()
    .map(|codec| codec.name().to_owned())
    .collect()
}

pub fn state(codec: &str) -> String {
    [&H264, &AV1]
        .into_iter()
        .find(|one| one.codec.name() == codec)
        .map_or_else(String::new, |one| lock(&one.state).text.clone())
}

/// The library of calls in memory: where it lies and all its bytes.
pub fn library() -> Result<(*mut u8, &'static [u8]), String> {
    // SAFETY: the library is loaded for good together with the plugin; its size stands in its own
    // header.
    unsafe {
        let library = GetModuleHandleW(w!("libwebrtc.dll")).map_err(|e| e.to_string())?;
        let base = library.0.cast::<u8>();
        let pe = base.add(base.add(0x3c).cast::<u32>().read_unaligned() as usize);
        let size = pe.add(24 + 56).cast::<u32>().read_unaligned() as usize;
        Ok((base, std::slice::from_raw_parts(base, size)))
    }
}

/// Puts a function of ours into a table of the library.
///
/// # Safety
/// `slot` is a place of a table with a function of the same signature, and ours can stand in for it
/// at any moment: a pointer is written at once, so a call from another thread gets either of them.
pub unsafe fn replace(slot: *mut *const c_void, ours: *const c_void) -> Result<(), String> {
    let mut before = PAGE_PROTECTION_FLAGS::default();
    // SAFETY: the memory of the table is given back the way it was.
    unsafe {
        VirtualProtect(slot.cast(), 8, PAGE_READWRITE, &mut before).map_err(|e| e.to_string())?;
        slot.write_volatile(ours);
        let _ = VirtualProtect(slot.cast(), 8, before, &mut before);
    }
    Ok(())
}

/// The planes of a picture (I420) that the library gives to an encoder.
///
/// # Safety
/// The pointers that are not null lead to planes of this size with rows of these lengths, and the
/// planes live as long as the result is used.
pub unsafe fn planes<'a>(
    bytes: [*const u8; 3],
    rows: [i32; 3],
    (width, height): (u32, u32),
) -> Result<[Plane<'a>; 3], String> {
    let plane = |n: usize, width: u32, height: u32| {
        let row = rows[n].unsigned_abs();
        if row < width || height == 0 || bytes[n].is_null() {
            return Err("got a strange picture");
        }
        // The last row may end right after its last point.
        let len = row as usize * (height as usize - 1) + width as usize;
        // SAFETY: see above.
        Ok((
            unsafe { std::slice::from_raw_parts(bytes[n], len) },
            row as usize,
        ))
    };
    Ok([
        plane(0, width, height)?,
        plane(1, width / 2, height / 2)?,
        plane(2, width / 2, height / 2)?,
    ])
}
