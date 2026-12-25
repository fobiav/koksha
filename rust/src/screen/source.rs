//! The capture for WebRTC: a source that takes pictures from us, its track, and the thread that
//! takes the pictures from the helper.

use std::ffi::c_void;
use std::io::{BufRead, BufReader, Write};
use std::os::windows::process::CommandExt;
use std::process::{Child, ChildStdin, Command, Stdio};
use std::ptr;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Condvar, Mutex, MutexGuard, OnceLock};
use std::time::{Duration, Instant};

use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
use windows::Win32::System::Threading::CREATE_NO_WINDOW;
use windows::core::{s, w};

use super::helper::{Memory, Told};
use super::{Preview, Ready, Want};
use crate::plugin::{self, Ref, method};
use crate::trials::PortableString;

/// The helper has ended by itself: a driver has gone. How soon to start another.
const AGAIN: Duration = Duration::from_millis(500);
/// Nobody looks at the preview after this long without a question.
const LOOKED: Duration = Duration::from_secs(1);
/// The start of the helper and of a driver.
const START: Duration = Duration::from_secs(5);

struct Capture {
    /// The id of the track for the plugin.
    id: String,
    track: Ref,
    shared: Arc<Shared>,
}

#[derive(Default)]
struct Shared {
    stop: AtomicBool,
    cursor: AtomicBool,
    helper: Mutex<Option<(Child, ChildStdin)>>,
    /// How the start has ended.
    started: Mutex<Option<Result<(), String>>>,
    starts: Condvar,
    preview: Mutex<Asked>,
    state: Mutex<String>,
}

impl Shared {
    fn start_ended(&self, how: Result<(), String>) {
        lock(&self.started).get_or_insert(how);
        self.starts.notify_all();
    }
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
        cursor: AtomicBool::new(want.cursor),
        ..Default::default()
    });
    let (own, name) = (shared.clone(), id.clone());
    std::thread::Builder::new()
        .name("screen capture".into())
        .spawn(move || {
            while !own.stop.load(Ordering::Relaxed) {
                let ended = run(&name, want, &own, &make, &source);
                // The first error is the answer to the one who opens the capture.
                own.start_ended(Err(ended));
                std::thread::sleep(AGAIN);
            }
        })
        .map_err(|e| e.to_string())?;
    lock(&ALL).push(Capture {
        id: id.clone(),
        track,
        shared,
    });
    Ok(id)
}

fn shared(id: &str) -> Option<Arc<Shared>> {
    Some(lock(&ALL).iter().find(|c| c.id == id)?.shared.clone())
}

pub fn ready(id: &str) -> Result<(), String> {
    let shared = shared(id).ok_or("closed")?;
    let started = lock(&shared.started);
    let (mut started, _) = shared
        .starts
        .wait_timeout_while(started, START, |s| s.is_none())
        .unwrap_or_else(|e| e.into_inner());
    started
        .take()
        .unwrap_or(Err("the helper does not answer".into()))
}

pub fn show_cursor(id: &str, on: bool) {
    let Some(shared) = shared(id) else {
        return;
    };
    shared.cursor.store(on, Ordering::Relaxed);
    if let Some((_, input)) = lock(&shared.helper).as_mut() {
        // If it has gone, the next one is started with the right cursor.
        let _ = writeln!(input, "{}", u8::from(on));
    }
}

pub fn close(id: &str) {
    let mut all = lock(&ALL);
    let closed: Vec<_> = all.extract_if(.., |c| c.id == id).collect();
    // Dropped after the lock: WebRTC may wait for its threads.
    drop(all);
    for c in closed {
        c.shared.stop.store(true, Ordering::Relaxed);
        if let Some((helper, _)) = lock(&c.shared.helper).as_mut() {
            let _ = helper.kill();
        }
    }
}

pub fn preview(id: &str, width: u32) -> Option<Preview> {
    let shared = shared(id)?;
    let mut asked = lock(&shared.preview);
    asked.last = Some((Instant::now(), width));
    asked.picture.take()
}

/// What the last capture does, for the journal; empty: there is none.
pub fn state() -> String {
    let last = lock(&ALL).last().map(|c| c.shared.clone());
    last.map(|c| lock(&c.state).clone()).unwrap_or_default()
}

/// Our track for the plugin, a reference already counted.
fn find(id: &[u8]) -> *mut c_void {
    match lock(&ALL).iter().find(|c| c.id.as_bytes() == id) {
        Some(c) => c.track.share(),
        None => ptr::null_mut(),
    }
}

/// Starts the helper and sends its pictures until it ends; returns why it has ended.
fn run(id: &str, want: Want, shared: &Shared, make: &Make, source: &Ref) -> String {
    let name = format!("Local\\koksha-{id}");
    let memory = match Memory::create(&name, want) {
        Ok(memory) => memory,
        Err(e) => return e.to_string(),
    };
    let want = Want {
        cursor: shared.cursor.load(Ordering::Relaxed),
        ..want
    };
    let started = std::env::current_exe().and_then(|app| {
        Command::new(app)
            .arg(super::ARGUMENT)
            .args(want.arguments())
            .arg(&name)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::null())
            .creation_flags(CREATE_NO_WINDOW.0)
            .spawn()
    });
    let mut helper = match started {
        Ok(helper) => helper,
        Err(e) => return e.to_string(),
    };
    let (Some(input), Some(output)) = (helper.stdin.take(), helper.stdout.take()) else {
        return "no way to talk".into();
    };
    *lock(&shared.helper) = Some((helper, input));
    let mut why = String::from("the helper has ended");
    // Closed before the helper was put in its place.
    if !shared.stop.load(Ordering::Relaxed) {
        for line in BufReader::new(output).lines() {
            match line.ok().as_deref().and_then(Told::parse) {
                Some(Told::Picture {
                    place,
                    width,
                    height,
                    spent,
                }) => {
                    shared.start_ended(Ok(()));
                    let Some(bytes) = memory.picture(place, width, height) else {
                        break;
                    };
                    let picture = Ready {
                        width,
                        height,
                        row: width,
                        bytes,
                    };
                    make.send(source, &picture);
                    show(shared, &picture);
                    *lock(&shared.state) =
                        format!("captured on the card, {:.1} ms", f64::from(spent) / 1000.0);
                }
                Some(Told::Failed(e)) => why = e,
                None => break,
            }
        }
    }
    let helper = lock(&shared.helper).take();
    if let Some((mut helper, _)) = helper {
        let _ = helper.kill();
        let _ = helper.wait();
    }
    why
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
