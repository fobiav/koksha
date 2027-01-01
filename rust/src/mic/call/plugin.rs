//! Windows and Linux: `RTCAudioProcessing::SetCapturePostProcessing`, and `SetRenderPreProcessing` to
//! know when the others sound. The `flutter_webrtc` plugin does
//! not expose it to Dart, so the object is taken from the plugin itself.

use std::ffi::c_void;
use std::sync::atomic::{AtomicI32, Ordering};

use super::{CALL, fresh, lock, process, renew};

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

static PLAYED_TABLE: ProcessingTable = ProcessingTable {
    initialize: on_played_start,
    process: on_played,
    reset: on_played_reset,
    release: on_release,
    destroy: [on_destroy; 2],
};

/// The same for what is played: it is only listened to.
static PLAYED: Processing = Processing {
    table: &PLAYED_TABLE,
};

/// Channels of the processed sound. There are two when something in the call is sent in stereo and
/// the echo canceller is off.
static CHANNELS: AtomicI32 = AtomicI32::new(1);

unsafe extern "system" fn on_initialize(_: *mut Processing, rate: i32, channels: i32) {
    CHANNELS.store(channels, Ordering::Relaxed);
    renew(&mut lock(&CALL), rate.unsigned_abs());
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
    process(samples);
    #[cfg(windows)]
    {
        super::taps::feed(samples);
        if crate::stereo::feed(samples, super::WEBRTC_FULL) {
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

unsafe extern "system" fn on_played_start(_: *mut Processing, _rate: i32, _channels: i32) {}

unsafe extern "system" fn on_played_reset(_: *mut Processing, _rate: i32) {}

unsafe extern "system" fn on_played(
    _: *mut Processing,
    _bands: i32,
    frames: i32,
    _size: i32,
    buffer: *mut f32,
) {
    let frames = usize::try_from(frames).unwrap_or(0);
    if buffer.is_null() || frames == 0 {
        return;
    }
    // SAFETY: as in `on_process`, here the samples are only read.
    let samples = unsafe { std::slice::from_raw_parts(buffer, frames) };
    fresh::others(samples, super::WEBRTC_FULL);
}

unsafe extern "system" fn on_reset(_: *mut Processing, rate: i32) {
    renew(&mut lock(&CALL), rate.unsigned_abs());
}

unsafe extern "system" fn on_release(_: *mut Processing) {}

unsafe extern "system" fn on_destroy(this: *mut Processing, _: u32) -> *mut Processing {
    this
}

pub fn open() -> bool {
    type SetPostProcessing = unsafe extern "system" fn(*mut c_void, *mut Processing);

    /// After the two methods of the counter and the destructor of `RTCAudioProcessing`.
    const SLOT: usize = if cfg!(windows) { 3 } else { 4 };
    /// `SetRenderPreProcessing` is right after it.
    const PLAYED_SLOT: usize = SLOT + 1;

    let Some(processing) = crate::trials::sound_processing() else {
        return false;
    };
    // SAFETY: the object lives as long as the plugin; the number of the method comes from the header
    // (1.7.0, `test/mic_test.dart` reminds to check it); `PROCESSING` lives forever.
    unsafe {
        let table = *processing.cast::<*const SetPostProcessing>();
        (*table.add(SLOT))(processing, (&raw const PROCESSING).cast_mut());
        (*table.add(PLAYED_SLOT))(processing, (&raw const PLAYED).cast_mut());
    }
    true
}
