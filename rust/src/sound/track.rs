//! The sound of a stream as a WebRTC track.

use std::ffi::c_void;
use std::ptr;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread::JoinHandle;
use std::time::Duration;

use super::{Capture, Of};
use crate::plugin::{self, SoundTrack};
use crate::record::mix::{Clock, RATE};

/// WebRTC takes sound by 10 ms: frames in a piece.
const PIECE: usize = RATE as usize / 100;

struct Open {
    /// The id of the track for the plugin.
    id: String,
    track: Arc<SoundTrack>,
    capture: Arc<Capture>,
    stop: Arc<AtomicBool>,
    feeder: Option<JoinHandle<()>>,
}

impl Drop for Open {
    fn drop(&mut self) {
        self.stop.store(true, Ordering::Relaxed);
        if let Some(t) = self.feeder.take() {
            let _ = t.join();
        }
    }
}

static ALL: Mutex<Vec<Open>> = Mutex::new(Vec::new());

fn all() -> MutexGuard<'static, Vec<Open>> {
    ALL.lock().unwrap_or_else(|e| e.into_inner())
}

pub fn open(window: Option<&str>) -> Result<String, String> {
    let of = match window {
        Some(id) => Of::window(id).ok_or("the window is closed")?,
        None => Of::Others,
    };
    let id = format!("sound-{:016x}", crate::stereo::number());
    let track = Arc::new(SoundTrack::new(&id, "koksha_screen").ok_or("no source of sound")?);
    plugin::add_track_lookup(find).ok_or("the plugin is not known")?;
    let capture = Arc::new(Capture::start(of));
    let stop = Arc::new(AtomicBool::new(false));
    let feeder = std::thread::Builder::new()
        .name("stream sound".into())
        .spawn({
            let (track, capture, stop) = (track.clone(), capture.clone(), stop.clone());
            move || feed(&track, &capture, &stop)
        })
        .map_err(|e| e.to_string())?;
    all().push(Open {
        id: id.clone(),
        track,
        capture,
        stop,
        feeder: Some(feeder),
    });
    Ok(id)
}

/// An even stream, silence too, by the clock.
fn feed(track: &SoundTrack, capture: &Capture, stop: &AtomicBool) {
    let mut clock = Clock::new();
    let mut waiting = Vec::<f32>::new();
    let mut piece = Vec::<i16>::with_capacity(PIECE * 2);
    while !stop.load(Ordering::Relaxed) {
        std::thread::sleep(Duration::from_millis(5));
        let mut due = clock.due();
        capture.mix_into(&mut due);
        waiting.extend(due);
        let whole = waiting.len() / (PIECE * 2) * (PIECE * 2);
        for part in waiting[..whole].as_chunks::<{ PIECE * 2 }>().0 {
            piece.clear();
            piece.extend(
                part.iter()
                    .map(|s| (s.clamp(-1.0, 1.0) * f32::from(i16::MAX)) as i16),
            );
            track.push(&piece, RATE, 2);
        }
        waiting.drain(..whole);
    }
}

pub fn close(id: &str) {
    // Dropped after the lock: the thread is waited for.
    let old: Vec<Open> = all().extract_if(.., |o| o.id == id).collect();
    drop(old);
}

pub fn state() -> String {
    all().last().map(|o| o.capture.state()).unwrap_or_default()
}

/// Our track for the plugin, a reference already counted.
fn find(id: &[u8]) -> *mut c_void {
    all()
        .iter()
        .find(|o| o.id.as_bytes() == id)
        .map_or(ptr::null_mut(), |o| o.track.share())
}
