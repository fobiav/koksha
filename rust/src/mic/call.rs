//! The microphone of a call: WebRTC has a place for custom processing at the very end
//! (`RTCAudioProcessing::SetCapturePostProcessing`), but the `flutter_webrtc` plugin does not expose
//! it to Dart, so the object is taken from the plugin itself.

use std::ffi::c_void;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, AtomicI32, AtomicU32, Ordering};

use super::whole::Whole;
use super::{AUTO_DB, auto_gain_db, fresh, lock, settings};

/// Full scale of samples inside WebRTC.
const WEBRTC_FULL: f32 = 32_768.0;

/// `RTCAudioProcessing::CustomProcessing`: a table of virtual methods. Visual C++ has one destructor
/// in it, other compilers two; nobody calls them.
#[repr(C)]
struct ProcessingTable {
    initialize: unsafe extern "system" fn(*mut Processing, i32, i32),
    process: unsafe extern "system" fn(*mut Processing, i32, i32, i32, *mut f32),
    reset: unsafe extern "system" fn(*mut Processing, i32),
    release: unsafe extern "system" fn(*mut Processing),
    destroy: [unsafe extern "system" fn(*mut Processing, u32) -> *mut Processing; 2],
}

#[repr(C)]
struct Processing {
    table: *const ProcessingTable,
}

// SAFETY: inside is only a pointer to a constant static table.
unsafe impl Sync for Processing {}

static TABLE: ProcessingTable = ProcessingTable {
    initialize: on_initialize,
    process: on_process,
    reset: on_reset,
    release: on_release,
    destroy: [on_destroy; 2],
};

/// The object for WebRTC: lives as long as the app runs and has no data.
static PROCESSING: Processing = Processing { table: &TABLE };

/// The processing of the call.
static CALL: Mutex<Option<Whole>> = Mutex::new(None);

/// The call is over: what the processing has taken is given back.
pub fn rest() {
    *lock(&CALL) = None;
    fresh::nets::free();
}

/// Whether a call is being processed.
pub fn busy() -> bool {
    lock(&CALL).is_some()
}

/// WebRTC starts anew whenever its own settings change; the sound goes on, so the state stays.
fn renew(rate: i32) {
    let rate = rate.unsigned_abs();
    let mut call = lock(&CALL);
    if !call.as_ref().is_some_and(|c| c.fits(rate)) {
        // First the old one gives its networks back.
        *call = None;
        *call = Some(Whole::new(rate, auto_gain_db()));
    }
}

/// Channels of the processed sound. There are two when something in the call is sent in stereo and
/// the echo canceller is off.
static CHANNELS: AtomicI32 = AtomicI32::new(1);

unsafe extern "system" fn on_initialize(_: *mut Processing, rate: i32, channels: i32) {
    CHANNELS.store(channels, Ordering::Relaxed);
    renew(rate);
}

unsafe extern "system" fn on_process(
    _: *mut Processing,
    _bands: i32,
    frames: i32,
    _size: i32,
    buffer: *mut f32,
) {
    let Ok(frames) = usize::try_from(frames) else {
        return;
    };
    if buffer.is_null() || frames == 0 {
        return;
    }
    // SAFETY: WebRTC passes the first channel, `frames` samples (10 ms), and does not touch them
    // until we return.
    let samples = unsafe { std::slice::from_raw_parts_mut(buffer, frames) };
    let rate = samples.len() as u32 * 100;
    {
        let now = *settings();
        let mut call = lock(&CALL);
        let call = call.get_or_insert_with(|| Whole::new(rate, auto_gain_db()));
        call.process(samples, WEBRTC_FULL, &now);
        if now.auto_gain {
            AUTO_DB.store(call.auto_db().to_bits(), Ordering::Relaxed);
        }
    }
    let loudest = samples.iter().fold(0.0f32, |m, s| m.max(s.abs())) / WEBRTC_FULL;
    // Positive `f32` compare like their bits.
    CALL_PEAK.fetch_max(loudest.to_bits(), Ordering::Relaxed);
    #[cfg(windows)]
    {
        taps::feed(samples);
        if crate::stereo::feed(samples, WEBRTC_FULL) {
            samples.fill(0.0);
        }
    }
    if CHANNELS.load(Ordering::Relaxed) == 2 {
        // SAFETY: the plugin gives only the first channel, but channels lie one after another in
        // one block (`ChannelBuffer` of WebRTC). Left as it is, the second one would carry the
        // unprocessed microphone past everything above.
        unsafe { std::ptr::copy_nonoverlapping(buffer, buffer.add(frames), frames) };
    }
}

/// The loudest sample sent to the call since the last poll (`f32` as bits).
static CALL_PEAK: AtomicU32 = AtomicU32::new(0);

/// `None`: the processing is not attached.
#[cfg(windows)]
pub fn call_level() -> Option<f32> {
    let peak = f32::from_bits(CALL_PEAK.swap(0, Ordering::Relaxed));
    ATTACHED.load(Ordering::Relaxed).then_some(peak)
}

/// Whether WebRTC calls [`PROCESSING`].
static ATTACHED: AtomicBool = AtomicBool::new(false);

unsafe extern "system" fn on_reset(_: *mut Processing, rate: i32) {
    renew(rate);
}

unsafe extern "system" fn on_release(_: *mut Processing) {}

unsafe extern "system" fn on_destroy(this: *mut Processing, _: u32) -> *mut Processing {
    this
}

/// The gain for this microphone is known already.
pub fn set_auto_gain_db(db: f32) {
    if let Some(call) = lock(&CALL).as_mut() {
        call.set_auto_db(db);
    }
}

pub fn attach() -> bool {
    type SetPostProcessing = unsafe extern "system" fn(*mut c_void, *mut Processing);

    /// After the two methods of the counter and the destructor of `RTCAudioProcessing`.
    const SLOT: usize = if cfg!(windows) { 3 } else { 4 };

    let Some(processing) = crate::trials::sound_processing() else {
        return false;
    };
    // SAFETY: the object lives as long as the plugin; the number of the method comes from the header
    // (1.7.0, `test/mic_test.dart` reminds to check it); `PROCESSING` lives forever.
    unsafe {
        let table = *processing.cast::<*const SetPostProcessing>();
        (*table.add(SLOT))(processing, (&raw const PROCESSING).cast_mut());
    }
    // Another call: nothing of the last one stays.
    *lock(&CALL) = None;
    ATTACHED.store(true, Ordering::Relaxed);
    true
}

#[cfg(windows)]
pub use taps::{Tap, tap};

/// Recordings that take the microphone of the call as the others hear it.
#[cfg(windows)]
mod taps {
    use std::sync::atomic::{AtomicU64, Ordering};
    use std::sync::{Arc, Mutex};

    use super::{ATTACHED, WEBRTC_FULL, lock};
    use crate::record::mix::Queue;

    static TAPS: Mutex<Vec<(u64, Arc<Mutex<Queue>>)>> = Mutex::new(Vec::new());
    static NEXT_TAP: AtomicU64 = AtomicU64::new(0);

    /// The microphone goes to a queue until this is dropped.
    pub struct Tap(u64);

    impl Drop for Tap {
        fn drop(&mut self) {
            lock(&TAPS).retain(|(id, _)| *id != self.0);
        }
    }

    /// Send the microphone of the call to `queue`. `None`: processing is not attached.
    pub fn tap(queue: Arc<Mutex<Queue>>) -> Option<Tap> {
        if !ATTACHED.load(Ordering::Relaxed) {
            return None;
        }
        let id = NEXT_TAP.fetch_add(1, Ordering::Relaxed);
        lock(&TAPS).push((id, queue));
        Some(Tap(id))
    }

    pub fn feed(samples: &[f32]) {
        for (_, queue) in lock(&TAPS).iter() {
            lock(queue).push_mono(samples, WEBRTC_FULL, samples.len() as u32 * 100);
        }
    }
}
