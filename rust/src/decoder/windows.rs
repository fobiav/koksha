//! The functions that stand in the tables of FFmpeg and libvpx instead of their own.

use std::collections::HashMap;
use std::ffi::c_void;
use std::mem::{offset_of, size_of};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::channel;
use std::sync::{Mutex, MutexGuard, OnceLock};
use std::time::Duration;

use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Memory::{PAGE_PROTECTION_FLAGS, PAGE_READWRITE, VirtualProtect};
use windows::core::w;

use super::card::{Card, Codec, Picture, supported};
use super::{header, table};

/// After so many failures the card is not used until the next start of the app.
const FAILURES: u32 = 3;
/// Smaller pictures cost the processor nothing.
const SMALL: u32 = 640 * 360;
/// A driver may think for a while when it is asked for the first time.
const ASK: Duration = Duration::from_secs(5);

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// What the card decodes here.
static HARDWARE: OnceLock<Vec<Codec>> = OnceLock::new();
static ALLOWED: AtomicBool = AtomicBool::new(true);
static STATE: Mutex<State> = Mutex::new(State {
    text: String::new(),
    failures: 0,
});

struct State {
    text: String,
    failures: u32,
}

fn say(text: String) {
    lock(&STATE).text = text;
}

pub fn state() -> String {
    lock(&STATE).text.clone()
}

pub fn allow(on: bool) {
    ALLOWED.store(on, Ordering::Relaxed);
}

pub fn hardware() -> Vec<String> {
    let found = HARDWARE.get_or_init(|| {
        let (tell, answer) = channel();
        std::thread::spawn(move || tell.send(supported()));
        let codecs = answer.recv_timeout(ASK).unwrap_or_default();
        if codecs.is_empty() {
            say("on the processor: the card decodes nothing".into());
        } else if let Err(e) = connect() {
            say(format!("on the processor: {e}"));
            return Vec::new();
        }
        codecs
    });
    found.iter().map(|c| c.name().to_owned()).collect()
}

/// Whether the next stream may go to the card.
fn working(codec: Codec) -> bool {
    ALLOWED.load(Ordering::Relaxed)
        && lock(&STATE).failures < FAILURES
        && HARDWARE.get().is_some_and(|all| all.contains(&codec))
}

// --- Streams ---

/// Which decoder has a stream now.
#[derive(Default)]
enum Way {
    #[default]
    Processor,
    Card(Box<Card>),
    /// The card has failed on this stream.
    Never,
}

/// What is known about a decoder of the library, by its address.
#[derive(Default)]
struct Stream {
    way: Way,
    /// VP9: where to take memory for pictures.
    memory: Option<Memory>,
    /// VP9: the last picture and the memory it lies in.
    shown: Option<(Box<Image>, Buffer)>,
    /// VP9: the last picture has not been taken yet.
    waiting: bool,
    /// Of the last key frame.
    size: (u32, u32),
}

// SAFETY: the pointers belong to the decoder, which WebRTC uses from one thread at a time.
unsafe impl Send for Stream {}

fn streams() -> MutexGuard<'static, HashMap<usize, Stream>> {
    static ALL: OnceLock<Mutex<HashMap<usize, Stream>>> = OnceLock::new();
    lock(ALL.get_or_init(Mutex::default))
}

/// What to do with a frame.
enum Step {
    /// The picture is ready.
    Shown,
    /// It is for the usual decoder.
    Pass,
    /// The stream goes to the usual decoder from the next key frame, which WebRTC asks for when it
    /// is told about a failure.
    Fail,
}

impl Stream {
    /// `size`: of a key frame.
    fn step(&mut self, codec: Codec, frame: &[u8], size: Option<(u32, u32)>) -> Step {
        let mut resized = false;
        if let Some((width, height)) = size {
            resized = self.size != (width, height);
            self.size = (width, height);
            let big = width.saturating_mul(height) > SMALL;
            match self.way {
                Way::Processor if big && working(codec) => match Card::start(codec) {
                    Ok(card) => self.way = Way::Card(Box::new(card)),
                    Err(e) => self.give_up(codec, &e),
                },
                Way::Card(_) if !big || !working(codec) => self.way = Way::Processor,
                _ => {}
            }
        }
        let Way::Card(card) = &mut self.way else {
            return Step::Pass;
        };
        let mut done = card.decode(frame, size);
        if resized && done.is_err() {
            // Not every card takes a new size on the way; a key frame can begin anew.
            done = Card::start(codec).and_then(|new| {
                **card = new;
                card.decode(frame, size)
            });
        }
        match done {
            Ok(()) => {
                let (picture, spent) = (&card.picture, card.spent);
                say(format!(
                    "{} {}x{} on the card, {spent:.1} ms",
                    codec.name(),
                    picture.width,
                    picture.height
                ));
                Step::Shown
            }
            Err(e) => {
                self.give_up(codec, &e);
                if size.is_some() {
                    Step::Pass
                } else {
                    Step::Fail
                }
            }
        }
    }

    fn give_up(&mut self, codec: Codec, why: &str) {
        self.way = Way::Never;
        let mut state = lock(&STATE);
        state.failures += 1;
        state.text = format!("{} on the processor: the card {why}", codec.name());
    }

    fn picture(&self) -> Option<&Picture> {
        match &self.way {
            Way::Card(card) => Some(&card.picture),
            _ => None,
        }
    }
}

/// Puts a picture into three planes: brightness and each colour apart (I420).
///
/// # Safety
/// The planes are as large as the picture asks for with these rows.
unsafe fn put(picture: &Picture, planes: [*mut u8; 3], rows: [usize; 3]) -> bool {
    let (width, height) = (picture.width, picture.height);
    let (half, halves) = (width.div_ceil(2), height.div_ceil(2));
    if planes.iter().any(|p| p.is_null()) || rows[0] < width || rows[1].min(rows[2]) < half {
        return false;
    }
    let wide = half * 2;
    let (light, colours) = picture.bytes.split_at(wide * halves * 2);
    // SAFETY: rows are within the planes, see above.
    unsafe {
        for (y, row) in light.chunks_exact(wide).take(height).enumerate() {
            std::ptr::copy_nonoverlapping(row.as_ptr(), planes[0].add(y * rows[0]), width);
        }
        for (y, row) in colours.chunks_exact(wide).enumerate() {
            let u = std::slice::from_raw_parts_mut(planes[1].add(y * rows[1]), half);
            let v = std::slice::from_raw_parts_mut(planes[2].add(y * rows[2]), half);
            for ((u, v), both) in u.iter_mut().zip(v).zip(row.as_chunks::<2>().0) {
                (*u, *v) = (both[0], both[1]);
            }
        }
    }
    true
}

// --- FFmpeg, H.264 ---

/// Places in the structures of FFmpeg, in bytes (looked up in the code of this library).
mod place {
    pub const CONTEXT_SIZE: usize = 0x70;
    pub const CONTEXT_WHOLE_SIZE: usize = 0x78;
    pub const CONTEXT_FORMAT: usize = 0x88;
    pub const CONTEXT_OWN_FORMAT: usize = 0x8c;
    pub const FRAME_ROWS: usize = 0x40;
    pub const FRAME_SIZE: usize = 0x68;
    pub const FRAME_FORMAT: usize = 0x74;
    pub const PACKET_BYTES: usize = 0x18;
    pub const PACKET_SIZE: usize = 0x20;
}
/// `AV_PIX_FMT_YUV420P`.
const I420: i32 = 0;
/// `AVERROR_INVALIDDATA`.
const INVALID: i32 = -1_094_995_529;

type H264Decode = unsafe extern "system" fn(*mut u8, *mut u8, *mut i32, *mut u8) -> i32;
type H264Close = unsafe extern "system" fn(*mut u8) -> i32;
type H264Memory = unsafe extern "system" fn(*mut u8, *mut u8, i32) -> i32;

unsafe extern "system" fn h264_decode(
    context: *mut u8,
    frame: *mut u8,
    got: *mut i32,
    packet: *mut u8,
) -> i32 {
    // SAFETY: FFmpeg gives live structures of its own for the time of the call.
    unsafe {
        let pass = || (original().h264_decode)(context, frame, got, packet);
        let bytes = packet.add(place::PACKET_BYTES).cast::<*const u8>().read();
        let size = packet.add(place::PACKET_SIZE).cast::<i32>().read();
        if bytes.is_null() || size <= 0 {
            return pass();
        }
        let data = std::slice::from_raw_parts(bytes, size as usize);
        let mut streams = streams();
        let stream = streams.entry(context as usize).or_default();
        // The lock of all streams is not held while the card works.
        let mut own = std::mem::take(stream);
        drop(streams);
        let step = own.step(Codec::H264, data, header::h264_size(data));
        let answer = match step {
            Step::Pass => None,
            Step::Fail => Some(INVALID),
            Step::Shown => Some(match own.picture() {
                Some(picture) if h264_show(context, frame, picture) => {
                    got.write(1);
                    size
                }
                _ => INVALID,
            }),
        };
        self::streams().insert(context as usize, own);
        answer.unwrap_or_else(pass)
    }
}

/// # Safety
/// Both are live structures of FFmpeg.
unsafe fn h264_show(context: *mut u8, frame: *mut u8, picture: &Picture) -> bool {
    let (width, height) = (picture.width as i32, picture.height as i32);
    // SAFETY: see `place`.
    unsafe {
        let set = |at: *mut u8, to: [i32; 2]| at.cast::<[i32; 2]>().write_unaligned(to);
        set(context.add(place::CONTEXT_SIZE), [width, height]);
        let block = |n: i32| (n + 15) / 16 * 16;
        set(
            context.add(place::CONTEXT_WHOLE_SIZE),
            [block(width), block(height)],
        );
        context.add(place::CONTEXT_FORMAT).cast::<i32>().write(I420);
        context
            .add(place::CONTEXT_OWN_FORMAT)
            .cast::<i32>()
            .write(I420);
        if (original().h264_memory)(context, frame, 0) < 0 {
            return false;
        }
        set(frame.add(place::FRAME_SIZE), [width, height]);
        frame.add(place::FRAME_FORMAT).cast::<i32>().write(I420);
        let planes = frame.cast::<[*mut u8; 3]>().read();
        let rows = frame.add(place::FRAME_ROWS).cast::<[i32; 3]>().read();
        put(picture, planes, rows.map(|r| r.max(0) as usize))
    }
}

unsafe extern "system" fn h264_close(context: *mut u8) -> i32 {
    streams().remove(&(context as usize));
    // SAFETY: the same object goes to its own function.
    unsafe { (original().h264_close)(context) }
}

// --- libvpx, VP9 ---

/// `vpx_codec_frame_buffer_t`.
#[repr(C)]
struct Buffer {
    bytes: *mut u8,
    size: usize,
    owner: *mut c_void,
}

type TakeMemory = unsafe extern "system" fn(*mut c_void, usize, *mut Buffer) -> i32;
type GiveMemory = unsafe extern "system" fn(*mut c_void, *mut Buffer) -> i32;

#[derive(Clone, Copy)]
struct Memory {
    take: TakeMemory,
    give: GiveMemory,
    whose: *mut c_void,
}

/// `vpx_image_t`.
#[repr(C)]
struct Image {
    format: u32,
    colours: u32,
    range: u32,
    width: u32,
    height: u32,
    depth: u32,
    shown_width: u32,
    shown_height: u32,
    render_width: u32,
    render_height: u32,
    x_shift: u32,
    y_shift: u32,
    planes: [*mut u8; 4],
    rows: [i32; 4],
    bits: i32,
    user: *mut c_void,
    bytes: *mut u8,
    bytes_owned: i32,
    self_made: i32,
    owner: *mut c_void,
}

const _: () = assert!(offset_of!(Image, planes) == 48 && offset_of!(Image, user) == 104);
const _: () = assert!(offset_of!(Image, owner) == 128 && size_of::<Image>() == 136);

/// `VPX_IMG_FMT_I420`.
const VPX_I420: u32 = 0x102;
/// `VPX_CODEC_ERROR`.
const VPX_ERROR: i32 = 1;

type Vp9Decode = unsafe extern "system" fn(*mut c_void, *const u8, u32, *mut c_void) -> i32;
type Vp9GetFrame = unsafe extern "system" fn(*mut c_void, *mut *const c_void) -> *mut Image;
type Vp9SetMemory = unsafe extern "system" fn(
    *mut c_void,
    Option<TakeMemory>,
    Option<GiveMemory>,
    *mut c_void,
) -> i32;
type Vp9Destroy = unsafe extern "system" fn(*mut c_void) -> i32;

impl Stream {
    /// Gives back the memory of the last picture. WebRTC holds it by itself while it is shown.
    fn give_back(&mut self) {
        self.waiting = false;
        if let (Some((_, mut buffer)), Some(memory)) = (self.shown.take(), self.memory) {
            // SAFETY: the memory was taken from the same owner.
            unsafe { (memory.give)(memory.whose, &mut buffer) };
        }
    }

    fn vp9_show(&mut self) -> bool {
        let (Some(memory), Some(picture)) = (self.memory, self.picture()) else {
            return false;
        };
        let (width, height) = (picture.width, picture.height);
        let row = width.next_multiple_of(64);
        let (light, colour) = (row * height, row / 2 * height.div_ceil(2));
        let mut buffer = Buffer {
            bytes: std::ptr::null_mut(),
            size: 0,
            owner: std::ptr::null_mut(),
        };
        let size = light + 2 * colour;
        // SAFETY: the owner gives memory of the asked size or nothing.
        unsafe {
            if (memory.take)(memory.whose, size, &mut buffer) < 0
                || buffer.bytes.is_null()
                || buffer.size < size
            {
                return false;
            }
            let u = buffer.bytes.add(light);
            let planes = [buffer.bytes, u, u.add(colour)];
            put(picture, planes, [row, row / 2, row / 2]);
            let half = (row / 2) as i32;
            let image = Image {
                format: VPX_I420,
                colours: 0,
                range: 0,
                width: row as u32,
                height: height as u32,
                depth: 8,
                shown_width: width as u32,
                shown_height: height as u32,
                render_width: width as u32,
                render_height: height as u32,
                x_shift: 1,
                y_shift: 1,
                planes: [planes[0], planes[1], planes[2], std::ptr::null_mut()],
                rows: [row as i32, half, half, 0],
                bits: 12,
                user: std::ptr::null_mut(),
                bytes: buffer.bytes,
                bytes_owned: 0,
                self_made: 0,
                owner: buffer.owner,
            };
            self.shown = Some((Box::new(image), buffer));
        }
        self.waiting = true;
        true
    }
}

unsafe extern "system" fn vp9_decode(
    this: *mut c_void,
    bytes: *const u8,
    size: u32,
    user: *mut c_void,
) -> i32 {
    // SAFETY: the same arguments go to the function they were meant for.
    let pass = || unsafe { (original().vp9_decode)(this, bytes, size, user) };
    if bytes.is_null() || size == 0 {
        return pass();
    }
    // SAFETY: WebRTC gives the frame for the time of the call.
    let data = unsafe { std::slice::from_raw_parts(bytes, size as usize) };
    let mut own = streams().remove(&(this as usize)).unwrap_or_default();
    own.give_back();
    let step = match own.memory {
        Some(_) => own.step(Codec::Vp9, data, header::vp9_size(data)),
        // It was made before the functions were replaced.
        None => Step::Pass,
    };
    let answer = match step {
        Step::Pass => None,
        Step::Shown if own.vp9_show() => Some(0),
        Step::Shown | Step::Fail => Some(VPX_ERROR),
    };
    streams().insert(this as usize, own);
    answer.unwrap_or_else(pass)
}

unsafe extern "system" fn vp9_get_frame(this: *mut c_void, at: *mut *const c_void) -> *mut Image {
    if let Some(stream) = streams().get_mut(&(this as usize))
        && matches!(stream.way, Way::Card(_))
    {
        return match &mut stream.shown {
            Some((image, _)) if std::mem::take(&mut stream.waiting) => &raw mut **image,
            _ => std::ptr::null_mut(),
        };
    }
    // SAFETY: the same arguments go to their own function.
    unsafe { (original().vp9_get_frame)(this, at) }
}

unsafe extern "system" fn vp9_set_memory(
    this: *mut c_void,
    take: Option<TakeMemory>,
    give: Option<GiveMemory>,
    whose: *mut c_void,
) -> i32 {
    let mut own = streams().remove(&(this as usize)).unwrap_or_default();
    own.give_back();
    own.memory = take
        .zip(give)
        .map(|(take, give)| Memory { take, give, whose });
    streams().insert(this as usize, own);
    // SAFETY: the same arguments go to their own function.
    unsafe { (original().vp9_set_memory)(this, take, give, whose) }
}

unsafe extern "system" fn vp9_destroy(this: *mut c_void) -> i32 {
    let own = streams().remove(&(this as usize));
    if let Some(mut own) = own {
        own.give_back();
    }
    // SAFETY: the same object goes to its own function.
    unsafe { (original().vp9_destroy)(this) }
}

// --- Tables ---

struct Original {
    h264_decode: H264Decode,
    h264_close: H264Close,
    h264_memory: H264Memory,
    vp9_decode: Vp9Decode,
    vp9_get_frame: Vp9GetFrame,
    vp9_set_memory: Vp9SetMemory,
    vp9_destroy: Vp9Destroy,
}

static ORIGINAL: OnceLock<Original> = OnceLock::new();

/// Stands in the tables only after the original functions are kept.
fn original() -> &'static Original {
    ORIGINAL.get().expect("kept before the tables are changed")
}

fn connect() -> Result<(), String> {
    // SAFETY: the library is loaded for good together with the plugin; its size stands in its own
    // header.
    let (base, image) = unsafe {
        let library = GetModuleHandleW(w!("libwebrtc.dll")).map_err(|e| e.to_string())?;
        let base = library.0.cast::<u8>();
        let pe = base.add(base.add(0x3c).cast::<u32>().read_unaligned() as usize);
        let size = pe.add(24 + 56).cast::<u32>().read_unaligned() as usize;
        (base, std::slice::from_raw_parts(base, size))
    };
    let tables = table::find_tables(image, base as usize).ok_or("the library is not known")?;
    let h264 = |slot| {
        base.wrapping_add(tables.h264 + slot)
            .cast::<*const c_void>()
    };
    let vp9 = |slot| base.wrapping_add(tables.vp9 + slot).cast::<*const c_void>();
    // SAFETY: the tables were recognised by what lies in them, and the signatures come from the
    // sources of the same versions. A pointer is written at once, so a call from another thread gets
    // either function, and each of ours can stand in for its own one at any moment.
    unsafe {
        let original = Original {
            h264_decode: std::mem::transmute::<*const c_void, H264Decode>(
                h264(table::H264_DECODE).read(),
            ),
            h264_close: std::mem::transmute::<*const c_void, H264Close>(
                h264(table::H264_CLOSE).read(),
            ),
            h264_memory: std::mem::transmute::<*const u8, H264Memory>(
                base.add(tables.memory).cast_const(),
            ),
            vp9_decode: std::mem::transmute::<*const c_void, Vp9Decode>(
                vp9(table::VP9_DECODE).read(),
            ),
            vp9_get_frame: std::mem::transmute::<*const c_void, Vp9GetFrame>(
                vp9(table::VP9_GET_FRAME).read(),
            ),
            vp9_set_memory: std::mem::transmute::<*const c_void, Vp9SetMemory>(
                vp9(table::VP9_SET_MEMORY).read(),
            ),
            vp9_destroy: std::mem::transmute::<*const c_void, Vp9Destroy>(
                vp9(table::VP9_DESTROY).read(),
            ),
        };
        ORIGINAL.set(original).map_err(|_| "connected already")?;
        for (slot, ours) in [
            (h264(table::H264_DECODE), h264_decode as *const c_void),
            (h264(table::H264_CLOSE), h264_close as *const c_void),
            (vp9(table::VP9_DECODE), vp9_decode as *const c_void),
            (vp9(table::VP9_GET_FRAME), vp9_get_frame as *const c_void),
            (vp9(table::VP9_SET_MEMORY), vp9_set_memory as *const c_void),
            (vp9(table::VP9_DESTROY), vp9_destroy as *const c_void),
        ] {
            let mut before = PAGE_PROTECTION_FLAGS::default();
            VirtualProtect(slot.cast(), 8, PAGE_READWRITE, &mut before)
                .map_err(|e| e.to_string())?;
            slot.write_volatile(ours);
            let _ = VirtualProtect(slot.cast(), 8, before, &mut before);
        }
    }
    say("the card is ready".into());
    Ok(())
}
