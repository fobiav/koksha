//! The capture for WebRTC: a source that takes pictures from us, its track, and the thread that
//! makes the pictures.

use std::ffi::c_void;
use std::ptr;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Sender, channel};
use std::sync::{Arc, Mutex, MutexGuard, OnceLock};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
use windows::core::{s, w};

use super::card::Ready;
use super::duplicate::{Duplicate, Look};
use super::{Preview, Want, fit};
use crate::plugin::{self, Ref, method};
use crate::trials::PortableString;

/// A still screen is sent again after this: a new viewer waits for a picture.
const STILL: Duration = Duration::from_millis(100);
/// The system has taken the screen away: how soon to ask again.
const AWAY: Duration = Duration::from_millis(100);
/// The card or the whole driver has gone.
const LOST: Duration = Duration::from_millis(500);
/// Nobody looks at the preview after this long without a question.
const LOOKED: Duration = Duration::from_secs(1);
/// The start of a driver.
const START: Duration = Duration::from_secs(3);

struct Capture {
    /// The id of the track for the plugin.
    id: String,
    track: Ref,
    screen: i64,
    shared: Arc<Shared>,
    /// `None`: has ended.
    thread: Option<JoinHandle<()>>,
}

struct Shared {
    stop: AtomicBool,
    cursor: AtomicBool,
    preview: Mutex<Asked>,
    /// Milliseconds for a picture, smoothed, and its size.
    spent: Mutex<(f64, (u32, u32))>,
}

#[derive(Default)]
struct Asked {
    /// When and how wide.
    last: Option<(Instant, u32)>,
    picture: Option<Preview>,
}

static ALL: Mutex<Vec<Capture>> = Mutex::new(Vec::new());

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

pub fn open(want: Want) -> Result<String, String> {
    let make = Make::find().ok_or("the library is not known")?;
    let id = format!("screen-{:016x}", crate::stereo::number());
    let (source, track) = make.source(&id).ok_or("no source of video")?;
    plugin::add_track_lookup(find).ok_or("the plugin is not known")?;
    let shared = Arc::new(Shared {
        stop: AtomicBool::new(false),
        cursor: AtomicBool::new(want.cursor),
        preview: Mutex::default(),
        spent: Mutex::default(),
    });
    free(want.screen);
    let (tell, started) = channel();
    let own = shared.clone();
    let thread = std::thread::Builder::new()
        .name("screen capture".into())
        .spawn(move || run(want, &own, &make, source, &tell))
        .map_err(|e| e.to_string())?;
    match started.recv_timeout(START) {
        Ok(Ok(())) => {}
        other => {
            shared.stop.store(true, Ordering::Relaxed);
            return Err(match other {
                Ok(Err(e)) => e,
                _ => "the card does not answer".into(),
            });
        }
    }
    lock(&ALL).push(Capture {
        id: id.clone(),
        track,
        screen: want.screen,
        shared,
        thread: Some(thread),
    });
    Ok(id)
}

/// The system gives a screen to an app once. While one stream is being replaced by another, the old
/// one stays with its last picture.
fn free(screen: i64) {
    let mut threads = Vec::new();
    for c in lock(&ALL).iter_mut().filter(|c| c.screen == screen) {
        c.shared.stop.store(true, Ordering::Relaxed);
        threads.extend(c.thread.take());
    }
    for thread in threads {
        let _ = thread.join();
    }
}

fn with<T>(id: &str, f: impl FnOnce(&Shared) -> T) -> Option<T> {
    let shared = lock(&ALL).iter().find(|c| c.id == id)?.shared.clone();
    Some(f(&shared))
}

pub fn show_cursor(id: &str, on: bool) {
    with(id, |c| c.cursor.store(on, Ordering::Relaxed));
}

pub fn close(id: &str) {
    let mut all = lock(&ALL);
    let closed: Vec<_> = all.extract_if(.., |c| c.id == id).collect();
    // Dropped after the lock: WebRTC may wait for its threads.
    drop(all);
    for c in closed {
        c.shared.stop.store(true, Ordering::Relaxed);
    }
}

pub fn preview(id: &str, width: u32) -> Option<Preview> {
    with(id, |c| {
        let mut asked = lock(&c.preview);
        asked.last = Some((Instant::now(), width));
        asked.picture.take()
    })?
}

/// What the last capture does, for the journal; empty: there is none.
pub fn state() -> String {
    let Some(shared) = lock(&ALL).last().map(|c| c.shared.clone()) else {
        return String::new();
    };
    let (spent, (width, height)) = *lock(&shared.spent);
    format!("captured on the card {width}x{height}, {spent:.1} ms")
}

/// Our track for the plugin, a reference already counted.
fn find(id: &[u8]) -> *mut c_void {
    match lock(&ALL).iter().find(|c| c.id.as_bytes() == id) {
        Some(c) => c.track.share(),
        None => ptr::null_mut(),
    }
}

fn run(want: Want, shared: &Shared, make: &Make, source: Ref, tell: &Sender<Result<(), String>>) {
    let mut screen = match Duplicate::open(want.screen) {
        Ok(screen) => {
            let _ = tell.send(Ok(()));
            screen
        }
        Err(e) => {
            let _ = tell.send(Err(e.to_string()));
            return;
        }
    };
    let period = Duration::from_secs(1) / want.fps.clamp(1, 240);
    let mut due = Instant::now();
    let mut sent = Instant::now();
    let mut cursor = want.cursor;
    let mut shown = false;
    while !shared.stop.load(Ordering::Relaxed) {
        std::thread::sleep(due.saturating_duration_since(Instant::now()));
        let still = (sent + STILL).saturating_duration_since(Instant::now());
        // Everything that has changed since the last picture comes as one: the extra pictures of a
        // fast screen cost nothing.
        let changed = match screen.look(still.as_millis() as u32) {
            Ok(Look::Changed) => true,
            Ok(Look::Same) => false,
            Err(_) => {
                std::thread::sleep(AWAY);
                false
            }
        };
        let now_cursor = shared.cursor.load(Ordering::Relaxed);
        if !changed && now_cursor == cursor && shown && sent.elapsed() < STILL {
            continue;
        }
        cursor = now_cursor;
        // The speed is kept on average, and a long pause is not caught up with.
        due = (due + period).max(Instant::now().checked_sub(period).unwrap_or(due));
        sent = Instant::now();
        let size = fit(screen.seen(), (want.width, want.height));
        let pointer = if cursor { screen.pointer } else { None };
        let painted = screen.painter.paint(size, screen.turn, pointer, |picture| {
            make.send(&source, &picture);
            show(shared, &picture);
        });
        match painted {
            Ok(done) => {
                shown |= done.is_some();
                let ms = sent.elapsed().as_secs_f64() * 1000.0;
                let (spent, seen) = &mut *lock(&shared.spent);
                *spent += (ms - *spent) * 0.05;
                *seen = screen.seen();
            }
            Err(_) => loop {
                std::thread::sleep(LOST);
                if shared.stop.load(Ordering::Relaxed) {
                    return;
                }
                if let Ok(again) = Duplicate::open(want.screen) {
                    screen = again;
                    break;
                }
            },
        }
    }
}

/// A small copy for the one who shares, if they are looking.
fn show(shared: &Shared, from: &Ready) {
    let mut asked = lock(&shared.preview);
    let Some((when, width)) = asked.last else {
        return;
    };
    if when.elapsed() > LOOKED || asked.picture.is_some() {
        return;
    }
    let step = from.width.div_ceil(width.max(1) as usize).max(1);
    let (w, h) = (from.width / step, from.height / step);
    let (light, colours) = from.bytes.split_at(from.row * from.height);
    let mut rgba = Vec::with_capacity(w * h * 4);
    for y in 0..h {
        for x in 0..w {
            let (x, y) = (x * step, y * step);
            let c = y / 2 * from.row + x / 2;
            let sum: u32 = (y..y + step)
                .flat_map(|y| &light[y * from.row + x..][..step])
                .map(|&v| u32::from(v))
                .sum();
            let l = 1.164 * (sum as f32 / (step * step) as f32 - 16.0);
            let u = f32::from(colours[c]) - 128.0;
            let v = f32::from(colours[c + from.width / 2]) - 128.0;
            rgba.extend([
                (l + 1.596 * v) as u8,
                (l - 0.392 * u - 0.813 * v) as u8,
                (l + 2.017 * u) as u8,
                255,
            ]);
        }
    }
    asked.picture = Some(Preview {
        width: w as u32,
        height: h as u32,
        rgba,
    });
}

// --- WebRTC ---

type NewConstraints = unsafe extern "system" fn(*mut *mut c_void) -> *mut c_void;
type NewFrame = unsafe extern "system" fn(
    *mut *mut c_void,
    i32,
    i32,
    *const u8,
    i32,
    *const u8,
    i32,
    *const u8,
    i32,
) -> *mut c_void;

/// Functions of the library that make its objects.
#[derive(Clone, Copy)]
struct Make {
    constraints: NewConstraints,
    frame: NewFrame,
}

impl Make {
    fn find() -> Option<Self> {
        static FOUND: OnceLock<Option<Make>> = OnceLock::new();
        *FOUND.get_or_init(|| {
            let constraints = s!(
                "?Create@RTCMediaConstraints@libwebrtc@@SA?AV?$scoped_refptr@VRTCMediaConstraints@libwebrtc@@@2@XZ"
            );
            let frame = s!(
                "?Create@RTCVideoFrame@libwebrtc@@SA?AV?$scoped_refptr@VRTCVideoFrame@libwebrtc@@@2@HHPEBEH0H0H@Z"
            );
            // SAFETY: the signatures are a part of the names.
            unsafe {
                let library = GetModuleHandleW(w!("libwebrtc.dll")).ok()?;
                Some(Self {
                    constraints: std::mem::transmute::<unsafe extern "system" fn() -> isize, NewConstraints>(GetProcAddress(
                        library,
                        constraints,
                    )?),
                    frame: std::mem::transmute::<unsafe extern "system" fn() -> isize, NewFrame>(GetProcAddress(library, frame)?),
                })
            }
        })
    }

    /// A source that takes pictures from us and its track.
    fn source(&self, id: &str) -> Option<(Ref, Ref)> {
        type CreateSource = unsafe extern "system" fn(
            *mut c_void,
            *mut *mut c_void,
            *mut PortableString,
            *mut *mut c_void,
        ) -> *mut c_void;
        type CreateTrack = unsafe extern "system" fn(
            *mut c_void,
            *mut *mut c_void,
            *mut *mut c_void,
            *mut PortableString,
        ) -> *mut c_void;
        // `RTCPeerConnectionFactory`, with the methods of a desktop.
        const CREATE_CUSTOM_VIDEO_SOURCE: usize = 13;
        const CREATE_VIDEO_TRACK: usize = 16;
        let factory = plugin::factory()?;
        // SAFETY: the numbers match the pinned version of the plugin. What is passed by value is
        // destroyed by the callee: strings are short and own no memory, references are counted.
        unsafe {
            let mut constraints = ptr::null_mut();
            (self.constraints)(&mut constraints);
            let mut out = ptr::null_mut();
            let mut label = PortableString::short("koksha_screen")?;
            method::<CreateSource>(factory, CREATE_CUSTOM_VIDEO_SOURCE)(
                factory,
                &mut out,
                &mut label,
                &mut constraints,
            );
            let source = Ref::from_raw(out)?;
            let mut given = source.share();
            let mut name = PortableString::short(id)?;
            let mut out = ptr::null_mut();
            method::<CreateTrack>(factory, CREATE_VIDEO_TRACK)(
                factory, &mut out, &mut given, &mut name,
            );
            Some((source, Ref::from_raw(out)?))
        }
    }

    fn send(&self, source: &Ref, picture: &Ready) {
        type OnCapturedFrame = unsafe extern "system" fn(*mut c_void, *mut *mut c_void);
        /// `RTCVideoSource`: after the counter and the destructor.
        const ON_CAPTURED_FRAME: usize = 3;
        let row = picture.row as i32;
        // SAFETY: the planes lie in the picture, see `Ready`; the library copies them. The reference
        // to the frame is given away.
        unsafe {
            let light = picture.bytes.as_ptr();
            let blue = light.add(picture.row * picture.height);
            let red = blue.add(picture.width / 2);
            let mut frame = ptr::null_mut();
            let (w, h) = (picture.width as i32, picture.height as i32);
            (self.frame)(&mut frame, w, h, light, row, blue, row, red, row);
            if !frame.is_null() {
                method::<OnCapturedFrame>(source.as_ptr(), ON_CAPTURED_FRAME)(
                    source.as_ptr(),
                    &mut frame,
                );
            }
        }
    }
}
