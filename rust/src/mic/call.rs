//! The microphone of a call: WebRTC has a place for custom processing at the very end, [`way`] is how
//! the sound gets here from it.

use std::sync::Mutex;
#[cfg(windows)]
use std::sync::atomic::AtomicBool;
use std::sync::atomic::{AtomicU32, Ordering};

use super::whole::Whole;
use super::{AUTO_DB, auto_gain_db, fresh, lock, settings};

#[cfg_attr(target_os = "android", path = "call/phone.rs")]
#[cfg_attr(not(target_os = "android"), path = "call/plugin.rs")]
mod way;

/// Full scale of samples inside WebRTC.
const WEBRTC_FULL: f32 = 32_768.0;

/// The processing of the call.
static CALL: Mutex<Option<Whole>> = Mutex::new(None);

/// The call is over: what the processing has taken is given back.
pub fn rest() {
    *lock(&CALL) = None;
    fresh::try_again();
    fresh::nets::free();
}

/// Whether a call is being processed.
#[cfg_attr(target_os = "android", allow(dead_code))]
pub fn busy() -> bool {
    lock(&CALL).is_some()
}

/// The processing for a sound of this rate. WebRTC starts anew whenever its own settings change; the
/// sound goes on, so the state stays.
fn renew(call: &mut Option<Whole>, rate: u32) -> &mut Whole {
    if !call.as_ref().is_some_and(|c| c.fits(rate)) {
        // First the old one gives its networks back.
        *call = None;
    }
    call.get_or_insert_with(|| Whole::new(rate, auto_gain_db()))
}

/// 10 ms of the microphone on its way to the call.
fn process(samples: &mut [f32]) {
    {
        let now = *settings();
        let mut call = lock(&CALL);
        let call = renew(&mut call, samples.len() as u32 * 100);
        call.process(samples, WEBRTC_FULL, &now);
        if now.auto_gain {
            AUTO_DB.store(call.auto_db().to_bits(), Ordering::Relaxed);
        }
    }
    let loudest = samples.iter().fold(0.0f32, |m, s| m.max(s.abs())) / WEBRTC_FULL;
    // Positive `f32` compare like their bits.
    CALL_PEAK.fetch_max(loudest.to_bits(), Ordering::Relaxed);
}

/// The loudest sample sent to the call since the last poll (`f32` as bits).
static CALL_PEAK: AtomicU32 = AtomicU32::new(0);

/// Whether the sound of the call comes here.
#[cfg(windows)]
static ATTACHED: AtomicBool = AtomicBool::new(false);

/// `None`: the processing is not attached.
#[cfg(windows)]
pub fn call_level() -> Option<f32> {
    let peak = f32::from_bits(CALL_PEAK.swap(0, Ordering::Relaxed));
    ATTACHED.load(Ordering::Relaxed).then_some(peak)
}

/// The gain for this microphone is known already.
pub fn set_auto_gain_db(db: f32) {
    if let Some(call) = lock(&CALL).as_mut() {
        call.set_auto_db(db);
    }
}

pub fn attach() -> bool {
    if !way::open() {
        return false;
    }
    // Another call: nothing of the last one stays.
    *lock(&CALL) = None;
    #[cfg(windows)]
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
