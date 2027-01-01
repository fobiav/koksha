//! Objects of the `flutter_webrtc` plugin from Rust (Windows). The plugin gives its object to other
//! plugins through the function `FlutterWebRTCPluginSharedInstance`, and the needed methods are
//! virtual, so they are called through the table. Method numbers come from the headers of
//! `flutter_webrtc` 1.7.0 (`flutter_webrtc_base.h`, `rtc_*.h`, `base/refcount.h`); when the plugin
//! version changes they must be checked, `test/mic_test.dart` reminds of it.

use std::ffi::c_void;
use std::ptr;
use std::sync::{Mutex, MutexGuard, OnceLock};

use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
use windows::core::{s, w};

use crate::trials::PortableString;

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

    /// One more counted reference, for someone who will give it back.
    pub fn share(&self) -> *mut c_void {
        type AddRef = unsafe extern "system" fn(*mut c_void) -> i32;
        // SAFETY: AddRef is the first method of `RefCountInterface`.
        unsafe {
            method::<AddRef>(self.0, 0)(self.0);
        }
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
    /// # Safety `self` is a live `std::string`.
    unsafe fn bytes(&self) -> &[u8] {
        let start = if self.capacity < 16 {
            self.data.as_ptr()
        } else {
            let mut long = [0u8; 8];
            long.copy_from_slice(&self.data[..8]);
            usize::from_ne_bytes(long) as *const u8
        };
        // SAFETY: the caller's word.
        unsafe { std::slice::from_raw_parts(start, self.len) }
    }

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

/// `RTCPeerConnectionFactory`, which makes sources and tracks; the plugin keeps it for good. It is
/// not given out, so it is read from the object and recognised by a neighbour that is.
pub fn factory() -> Option<*mut c_void> {
    /// `FlutterWebRTCBase` in pointers: the table, two flags, the factory, three devices, the sound
    /// processing.
    const FACTORY: usize = 2;
    const AUDIO_PROCESSING: usize = 6;
    let base = instance()?.cast::<*mut c_void>();
    // Starts WebRTC if it has not started yet.
    let processing = audio_processing()?;
    // SAFETY: the object is longer than that.
    unsafe {
        let factory = *base.add(FACTORY);
        (*base.add(AUDIO_PROCESSING) == processing.as_ptr() && !factory.is_null())
            .then_some(factory)
    }
}

/// `MediaTrackForId`.
type Find =
    unsafe extern "system" fn(*mut c_void, *mut *mut c_void, *const CppString) -> *mut c_void;

/// Finds a track by the bytes of its id: a counted reference or null.
type Lookup = fn(&[u8]) -> *mut c_void;

/// What the plugin itself looks with.
static PLUGIN_LOOKUP: OnceLock<Find> = OnceLock::new();
/// Where our tracks are looked for.
static OUR_LOOKUPS: Mutex<Vec<Lookup>> = Mutex::new(Vec::new());

fn our_lookups() -> MutexGuard<'static, Vec<Lookup>> {
    OUR_LOOKUPS.lock().unwrap_or_else(|e| e.into_inner())
}

unsafe extern "system" fn find_everywhere(
    this: *mut c_void,
    out: *mut *mut c_void,
    id: *const CppString,
) -> *mut c_void {
    let Some(plugin) = PLUGIN_LOOKUP.get() else {
        return out.cast();
    };
    let all = our_lookups().clone();
    // SAFETY: the plugin passes a live string and a place for the reference.
    unsafe {
        let id_bytes = (*id).bytes();
        let found = all.iter().map(|ours| ours(id_bytes)).find(|t| !t.is_null());
        let Some(found) = found else {
            return plugin(this, out, id);
        };
        *out = found;
    }
    out.cast()
}

/// The plugin cannot be given a track, so its way of looking for one is extended: the object gets a
/// copy of its table with another `MediaTrackForId`, once for the whole run. Call from the interface
/// thread.
pub fn add_track_lookup(ours: Lookup) -> Option<()> {
    /// All the virtual methods of `FlutterWebRTCBase` and the destructor of the class built on it.
    const METHODS: usize = 5;
    let mut all = our_lookups();
    if all.iter().any(|known| std::ptr::fn_addr_eq(*known, ours)) {
        return Some(());
    }
    if PLUGIN_LOOKUP.get().is_some() {
        all.push(ours);
        return Some(());
    }
    let base = instance()?;
    // SAFETY: in Visual C++ a pointer to the description of the class comes before the methods. The
    // object can be written to, and other threads do not call its methods.
    unsafe {
        PLUGIN_LOOKUP.set(method::<Find>(base, 1)).ok()?;
        all.push(ours);
        let object = base.cast::<*const *const c_void>();
        let mut table = [ptr::null::<c_void>(); METHODS + 1];
        ptr::copy_nonoverlapping((*object).sub(1), table.as_mut_ptr(), METHODS + 1);
        table[2] = find_everywhere as *const c_void;
        *object = Box::leak(Box::new(table)).as_ptr().add(1);
    }
    Some(())
}

/// A call track (own or someone's) by its `id`. Call from the interface thread.
pub fn track(id: &str) -> Option<Ref> {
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

/// Tells WebRTC that a local video track is a screen (`ContentHint::kDetailed`). The plugin marks
/// nothing, and the encoder takes the screen for a camera: it smooths out the "noise" and lowers the
/// resolution by itself. `false`: it did not work out, the stream goes on as it was.
///
/// A screen is also sent evenly: every frame is stretched over the time until the next one, 20-30 ms
/// of delay that nobody notices, except for the one who moves the mouse there. `hurry`
/// (`ContentHint::kFluid`) sends each frame at once. It can be changed at any time: the encoder
/// starts again with a whole frame. Call from the interface thread.
pub fn mark_as_screen(id: &str, hurry: bool) -> bool {
    type Hint = unsafe extern "system" fn(*mut c_void) -> i32;
    type SetHint = unsafe extern "system" fn(*mut c_void, i32);
    // The libwebrtc track (`VideoTrackImpl`): after the methods of `RTCVideoTrack`.
    const RTC_TRACK: usize = 10;
    // `webrtc::VideoTrackInterface`, m150 (`api/media_stream_interface.h`).
    const CONTENT_HINT: usize = 11;
    const SET_CONTENT_HINT: usize = 12;
    /// `kNone`, `kFluid`, `kDetailed`, `kText`.
    const HINTS: std::ops::Range<i32> = 0..4;
    let wanted = if hurry { 1 } else { 2 };
    let Some(track) = track(id) else {
        return false;
    };
    let mut inner = ptr::null_mut();
    // SAFETY: the numbers match the pinned version of the plugin. `rtc_track()` returns a counted
    // `scoped_refptr`; both hint methods can be called from any thread.
    unsafe {
        method::<Getter>(track.as_ptr(), RTC_TRACK)(track.as_ptr(), &mut inner);
        let Some(inner) = Ref::from_raw(inner) else {
            return false;
        };
        let hint = method::<Hint>(inner.as_ptr(), CONTENT_HINT);
        if !HINTS.contains(&hint(inner.as_ptr())) {
            return false;
        }
        method::<SetHint>(inner.as_ptr(), SET_CONTENT_HINT)(inner.as_ptr(), wanted);
        hint(inner.as_ptr()) == wanted
    }
}

// --- Pictures of a shared window ---

/// A minimized window, and one that goes to the full screen or back, has no picture for a moment, and
/// the capture gives a black one of 1x1 instead. Viewers would see the stream break, and the encoder
/// would start anew twice, so the last real picture stands in for it. `false`: this is not a track of
/// the plugin's own capture. Call from the interface thread; the plugin lets go by itself when the
/// track is closed.
pub fn keep_last_picture(id: &str) -> bool {
    type Add = unsafe extern "system" fn(*mut c_void, *const CppString, *const Keeper) -> bool;
    /// `AddVideoProcessor`; adding the same one again changes nothing.
    const ADD_VIDEO_PROCESSOR: usize = 2;
    let Some(base) = instance() else {
        return false;
    };
    // Of the window shared before.
    last_picture().take();
    let name = CppString::borrowed(id);
    // SAFETY: the number comes from `flutter_webrtc_base.h`; the string is only read during the call,
    // the keeper lives for good.
    unsafe { method::<Add>(base, ADD_VIDEO_PROCESSOR)(base, &name, &KEEPER) }
}

/// `RTCVideoProcessor`: only a table of methods.
#[repr(C)]
struct Keeper {
    table: &'static KeeperTable,
}

#[repr(C)]
struct KeeperTable {
    process:
        unsafe extern "system" fn(*mut Keeper, *mut *mut c_void, *mut *mut c_void) -> *mut c_void,
    destroy: unsafe extern "system" fn(*mut Keeper, u32) -> *mut Keeper,
}

static KEEPER: Keeper = Keeper {
    table: &KeeperTable {
        process,
        destroy: keep,
    },
};

/// The capture writes into the same picture again and again, but makes a new one when the size
/// changes, so this one is whole when it is needed.
static LAST_PICTURE: Mutex<Option<Ref>> = Mutex::new(None);

fn last_picture() -> MutexGuard<'static, Option<Ref>> {
    LAST_PICTURE.lock().unwrap_or_else(|e| e.into_inner())
}

unsafe extern "system" fn process(
    _: *mut Keeper,
    out: *mut *mut c_void,
    frame: *mut *mut c_void,
) -> *mut c_void {
    type Size = unsafe extern "system" fn(*mut c_void) -> i32;
    // `RTCVideoFrame`.
    const WIDTH: usize = 4;
    const HEIGHT: usize = 5;
    /// Smaller is not a window.
    const SMALLEST: i32 = 16;
    // SAFETY: by Visual C++ rules the frame is passed as a pointer to a reference that we release,
    // `Ref` does that; the result is a counted reference, null means no picture at all.
    unsafe {
        let given = Ref::from_raw(*frame);
        let mut last = last_picture();
        if let Some(given) = given {
            let f = given.as_ptr();
            if method::<Size>(f, WIDTH)(f).min(method::<Size>(f, HEIGHT)(f)) >= SMALLEST {
                *last = Some(given);
            }
        }
        *out = last.as_ref().map_or(ptr::null_mut(), Ref::share);
    }
    out.cast()
}

// --- Sound of a track ---

/// Gets 10 ms of sound: samples, rate, channels.
type OnSound = Box<dyn Fn(&[i16], u32, usize) + Send + Sync>;

/// `AudioTrackSink`: a method table and where the sound goes.
#[repr(C)]
struct SoundSink {
    table: *const SoundTable,
    into: OnSound,
}

#[repr(C)]
struct SoundTable {
    on_data: unsafe extern "system" fn(*mut SoundSink, *const i16, i32, i32, usize, usize),
    destroy: unsafe extern "system" fn(*mut SoundSink, u32) -> *mut SoundSink,
}

static SOUND_TABLE: SoundTable = SoundTable {
    on_data,
    destroy: keep,
};

/// Destructor: the memory is ours, WebRTC does not free it.
pub unsafe extern "system" fn keep<T>(this: *mut T, _: u32) -> *mut T {
    this
}

unsafe extern "system" fn on_data(
    this: *mut SoundSink,
    data: *const i16,
    bits: i32,
    rate: i32,
    channels: usize,
    frames: usize,
) {
    if data.is_null() || bits != 16 {
        return;
    }
    // SAFETY: WebRTC passes `frames` samples per channel; `this` lives until unsubscribing.
    unsafe {
        let pcm = std::slice::from_raw_parts(data, frames * channels);
        ((*this).into)(pcm, rate.unsigned_abs(), channels);
    }
}

/// The sound of a track goes to a function until this is dropped.
pub struct SoundTap {
    track: Ref,
    sink: *mut SoundSink,
}

// SAFETY: the function can be called from any thread, its memory is freed only after unsubscribing.
unsafe impl Send for SoundTap {}

/// Methods of `RTCAudioTrack`.
type Attach = unsafe extern "system" fn(*mut c_void, *mut c_void);
const ADD_SINK: usize = 9;
const REMOVE_SINK: usize = 10;

impl SoundTap {
    pub fn new(track: Ref, into: impl Fn(&[i16], u32, usize) + Send + Sync + 'static) -> Self {
        let sink = Box::into_raw(Box::new(SoundSink {
            table: &SOUND_TABLE,
            into: Box::new(into),
        }));
        // SAFETY: method numbers come from the headers, the receiver lives until unsubscribing.
        unsafe {
            method::<Attach>(track.as_ptr(), ADD_SINK)(track.as_ptr(), sink.cast());
        }
        Self { track, sink }
    }
}

impl Drop for SoundTap {
    fn drop(&mut self) {
        let track = self.track.as_ptr();
        // SAFETY: unsubscribing waits for the current call to end, nobody needs the receiver after
        // it.
        unsafe {
            method::<Attach>(track, REMOVE_SINK)(track, self.sink.cast());
            drop(Box::from_raw(self.sink));
        }
    }
}

/// A track whose sound comes from us as is, without any processing.
pub struct SoundTrack {
    source: Ref,
    track: Ref,
}

// SAFETY: a source takes sound from any thread; references are counted atomically.
unsafe impl Sync for SoundTrack {}

impl SoundTrack {
    /// `id` is for the plugin, see [`add_track_lookup`]; `label` is short.
    pub fn new(id: &str, label: &str) -> Option<Self> {
        /// The label, the kind and four settings of processing, a byte each. Returns a counted
        /// reference by the second parameter.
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

        let factory = factory()?;
        // SAFETY: the numbers match the pinned version of the plugin. Strings passed by value are
        // destroyed by the callee, ours are short and own no memory; the same with the reference to
        // the source, so it gets one of its own.
        unsafe {
            let mut out = ptr::null_mut();
            let mut label = PortableString::short(label)?;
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
            let track = Ref::from_raw(out)?;
            Some(Self { source, track })
        }
    }

    /// 10 ms of sound, channels one after another in every frame.
    pub fn push(&self, sound: &[i16], rate: u32, channels: usize) {
        type CaptureFrame =
            unsafe extern "system" fn(*mut c_void, *const c_void, i32, i32, usize, usize);
        /// `RTCAudioSource`: after the counter and the destructor.
        const CAPTURE_FRAME: usize = 3;
        let source = self.source.as_ptr();
        // SAFETY: the method number comes from the header; the sound is only read, during the call.
        unsafe {
            method::<CaptureFrame>(source, CAPTURE_FRAME)(
                source,
                sound.as_ptr().cast(),
                16,
                rate as i32,
                channels,
                sound.len() / channels,
            );
        }
    }

    /// One more counted reference to the track, for the plugin.
    pub fn share(&self) -> *mut c_void {
        self.track.share()
    }
}
