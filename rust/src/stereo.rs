//! The voice in stereo (Windows). WebRTC makes one channel of a microphone, so the voice goes by a
//! track of its own: the sound of the call microphone, already processed, is put in its place
//! ([`crate::mic::place`]) and handed to a WebRTC source as is. The usual microphone track stays, but
//! is silent meanwhile.
//!
//! The sound comes only from the processing of the call microphone, and only while [`play`] is on:
//! nothing else can get into the track.

use std::ffi::c_void;
use std::ptr;
use std::sync::{Mutex, MutexGuard};

use crate::mic::place::{Place, Space};
use crate::plugin::{self, Ref, method};
use crate::trials::PortableString;

struct Voice {
    /// The id of the track for the plugin.
    id: String,
    track: Ref,
    source: Ref,
    playing: bool,
    space: Option<Space>,
    sound: Vec<i16>,
}

static VOICE: Mutex<Option<Voice>> = Mutex::new(None);
static PLACE: Mutex<Place> = Mutex::new(Place {
    pan: 0.0,
    distance: 0.0,
});

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

pub fn set_place(place: Place) {
    *lock(&PLACE) = place;
}

/// Makes the track and returns its id; `None`: this version of the plugin is different. Call from the
/// interface thread.
pub fn open() -> Option<String> {
    let id = format!("voice-{:016x}", number());
    let (source, track) = create(&id)?;
    plugin::add_track_lookup(find)?;
    let new = Voice {
        id: id.clone(),
        track,
        source,
        playing: false,
        space: None,
        sound: Vec::new(),
    };
    // Dropped after the lock: WebRTC may wait for its threads.
    let old = lock(&VOICE).replace(new);
    drop(old);
    Some(id)
}

/// While on, the voice goes to the stereo track `id` and the usual one is silent.
pub fn play(id: &str, on: bool) {
    if let Some(v) = lock(&VOICE).as_mut().filter(|v| v.id == id) {
        v.playing = on;
        v.space = None;
    }
}

/// A track of another call, opened later, stays.
pub fn close(id: &str) {
    let old = lock(&VOICE).take_if(|v| v.id == id);
    drop(old);
}

/// A number for an id.
pub fn number() -> u64 {
    use std::hash::{BuildHasher, Hasher};
    std::collections::hash_map::RandomState::new()
        .build_hasher()
        .finish()
}

/// 10 ms of the processed microphone. `true`: they have gone to the stereo track.
pub fn feed(samples: &[f32], full: f32) -> bool {
    type CaptureFrame =
        unsafe extern "system" fn(*mut c_void, *const c_void, i32, i32, usize, usize);
    /// `RTCAudioSource`: after the counter and the destructor.
    const CAPTURE_FRAME: usize = 3;

    let mut guard = lock(&VOICE);
    let Some(v) = guard.as_mut().filter(|v| v.playing) else {
        return false;
    };
    let place = *lock(&PLACE);
    let rate = samples.len() as u32 * 100;
    let space = match &mut v.space {
        Some(s) if s.rate() == rate => s,
        s => s.insert(Space::new(rate, place)),
    };
    v.sound.clear();
    space.process(samples, full, place, &mut v.sound);
    let source = v.source.as_ptr();
    // SAFETY: the method number comes from the header; the sound is only read, during the call.
    unsafe {
        method::<CaptureFrame>(source, CAPTURE_FRAME)(
            source,
            v.sound.as_ptr().cast(),
            16,
            rate as i32,
            2,
            samples.len(),
        );
    }
    true
}

/// Our track for the plugin, a reference already counted.
fn find(id: &[u8]) -> *mut c_void {
    match lock(&VOICE).as_ref() {
        Some(v) if v.id.as_bytes() == id => v.track.share(),
        _ => ptr::null_mut(),
    }
}

/// A source that takes sound from us and its track.
fn create(id: &str) -> Option<(Ref, Ref)> {
    /// The label, the kind and four settings of processing, a byte each. Returns a counted reference
    /// by the second parameter.
    type CreateSource = unsafe extern "system" fn(
        *mut c_void,
        *mut *mut c_void,
        *mut PortableString,
        i32,
        u32,
    ) -> *mut c_void;
    type CreateTrack = unsafe extern "system" fn(
        *mut c_void,
        *mut *mut c_void,
        *mut *mut c_void,
        *mut PortableString,
    ) -> *mut c_void;
    // `RTCPeerConnectionFactory`, with the methods of a desktop.
    const CREATE_AUDIO_SOURCE: usize = 11;
    const CREATE_AUDIO_TRACK: usize = 15;
    const CUSTOM: i32 = 1;
    const NO_PROCESSING: u32 = 0;

    let factory = plugin::factory()?;
    // SAFETY: the numbers match the pinned version of the plugin. Strings passed by value are
    // destroyed by the callee, ours are short and own no memory; the same with the reference to the
    // source, so it gets one of its own.
    unsafe {
        let mut out = ptr::null_mut();
        let mut label = PortableString::short("koksha_voice")?;
        method::<CreateSource>(factory, CREATE_AUDIO_SOURCE)(
            factory,
            &mut out,
            &mut label,
            CUSTOM,
            NO_PROCESSING,
        );
        let source = Ref::from_raw(out)?;
        let mut given = source.share();
        let mut name = PortableString::short(id)?;
        let mut out = ptr::null_mut();
        method::<CreateTrack>(factory, CREATE_AUDIO_TRACK)(
            factory, &mut out, &mut given, &mut name,
        );
        Some((source, Ref::from_raw(out)?))
    }
}
