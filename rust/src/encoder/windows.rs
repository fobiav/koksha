//! The encoder of the video card through Media Foundation, and the methods that stand in the table of
//! OpenH264 instead of its own.
//!
//! An encoder lives in its own thread, and WebRTC waits for each frame: if a driver hangs, only that
//! thread is lost, and the frame is compressed on the processor.

use std::collections::HashMap;
use std::ffi::c_void;
use std::mem::{ManuallyDrop, offset_of, size_of};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::sync::{Arc, Mutex, MutexGuard, OnceLock};
use std::time::{Duration, Instant};

use windows::Win32::Media::MediaFoundation::*;
use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx, CoTaskMemFree};
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Memory::{PAGE_PROTECTION_FLAGS, PAGE_READWRITE, VirtualProtect};
use windows::Win32::System::Variant::VARIANT;
use windows::core::{Interface, PWSTR, w};

use super::stream::{Rate, clean, keep_header, to_nv12};
use super::table;

/// The first frame starts the driver.
const START: Duration = Duration::from_secs(2);
/// Then a frame takes milliseconds; more than this means that the driver hangs.
const FRAME: Duration = Duration::from_millis(500);
/// How long one frame may be on its way: what a card may spend on it above the speed.
const BURST: Duration = Duration::from_millis(100);
/// After so many failures the card is not used until the next start of the app.
const FAILURES: u32 = 3;
/// Smaller pictures cost the processor nothing.
const SMALL: i32 = 640 * 360;

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

// --- The encoder of the card ---

#[derive(Clone, Copy)]
struct Format {
    width: u32,
    height: u32,
    fps: u32,
    bits: u32,
}

/// A picture for the thread of the encoder.
struct Frame {
    picture: IMFMediaBuffer,
    /// Since the start, in 100 ns.
    time: i64,
    key: bool,
    bits: u32,
}

// SAFETY: memory buffers of Media Foundation can be used from any thread.
unsafe impl Send for Frame {}

/// A frame and whether it is a key one.
type Encoded = Result<(Vec<u8>, bool), String>;

/// Encoders of video cards in the order in which to try them. `KOKSHA_ENCODER=system` adds the ones
/// that work on the processor: for a check on a computer without a video card.
fn installed() -> windows::core::Result<Vec<(String, IMFActivate)>> {
    let mut flags = MFT_ENUM_FLAG_HARDWARE | MFT_ENUM_FLAG_SORTANDFILTER;
    if std::env::var_os("KOKSHA_ENCODER").is_some_and(|v| v == "system") {
        flags |= MFT_ENUM_FLAG_SYNCMFT;
    }
    let output = MFT_REGISTER_TYPE_INFO {
        guidMajorType: MFMediaType_Video,
        guidSubtype: MFVideoFormat_H264,
    };
    let mut list: *mut Option<IMFActivate> = std::ptr::null_mut();
    let mut count = 0;
    let mut found = Vec::new();
    // SAFETY: the system gives a list of `count` counted references, which are taken out of it, and
    // the list itself is freed.
    unsafe {
        MFTEnumEx(
            MFT_CATEGORY_VIDEO_ENCODER,
            flags,
            None,
            Some(&output),
            &mut list,
            &mut count,
        )?;
        for i in 0..count as usize {
            if let Some(one) = (*list.add(i)).take() {
                found.push((name_of(&one), one));
            }
        }
        CoTaskMemFree(Some(list.cast()));
    }
    // Laptops have two cards. The one of NVIDIA gives a better picture and has a separate chip for
    // this, the other one has to draw the screen as well. The sort keeps the rest in order.
    found.sort_by_key(|(name, _)| !name.contains("NVIDIA"));
    Ok(found)
}

fn name_of(one: &IMFActivate) -> String {
    let mut text = PWSTR::null();
    let mut len = 0;
    // SAFETY: the system allocates a string, which is copied and freed.
    unsafe {
        if one
            .GetAllocatedString(&MFT_FRIENDLY_NAME_Attribute, &mut text, &mut len)
            .is_err()
        {
            return String::new();
        }
        let name = text.to_string().unwrap_or_default();
        CoTaskMemFree(Some(text.0.cast()));
        name
    }
}

/// What the thread works with.
struct Work {
    transform: IMFTransform,
    /// Encoders of cards say themselves when they want a frame and when one is ready.
    events: Option<IMFMediaEventGenerator>,
    options: Option<ICodecAPI>,
    /// The encoder gives memory for the result itself.
    own_memory: bool,
    output_size: u32,
    /// How many frames it is ready to take.
    wanted: u32,
    duration: i64,
    bits: u32,
    header: Vec<u8>,
}

impl Work {
    fn open(name: &str, format: Format) -> windows::core::Result<Self> {
        // SAFETY: usual calls of Media Foundation, all objects live until the end of the function
        // or go to the result.
        unsafe {
            // Someone else could have started the thread's COM otherwise: it does not matter here.
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            MFStartup(MF_VERSION, MFSTARTUP_LITE)?;
            let (_, activate) = installed()?
                .into_iter()
                .find(|(n, _)| n == name)
                .ok_or(MF_E_NOT_FOUND)?;
            let transform: IMFTransform = activate.ActivateObject()?;
            let mut events = None;
            if let Ok(about) = transform.GetAttributes()
                && about.GetUINT32(&MF_TRANSFORM_ASYNC).unwrap_or(0) != 0
            {
                about.SetUINT32(&MF_TRANSFORM_ASYNC_UNLOCK, 1)?;
                events = Some(transform.cast::<IMFMediaEventGenerator>()?);
            }
            let options = transform.cast::<ICodecAPI>().ok();
            let mut work = Self {
                transform,
                events,
                options,
                own_memory: false,
                output_size: 0,
                wanted: 0,
                duration: 10_000_000 / i64::from(format.fps),
                bits: format.bits,
                header: Vec::new(),
            };
            // Some of these are not known to every card; without them it is only a little slower or
            // the picture is a little worse.
            work.set(&CODECAPI_AVLowLatencyMode, VARIANT::from(true));
            work.set(
                &CODECAPI_AVEncCommonRateControlMode,
                VARIANT::from(eAVEncCommonRateControlMode_CBR.0 as u32),
            );
            work.set_speed(format.bits);
            work.set(&CODECAPI_AVEncMPVDefaultBPictureCount, VARIANT::from(0u32));
            // Key frames come only when a viewer asks: each of them is a jump of the speed.
            work.set(&CODECAPI_AVEncMPVGOPSize, VARIANT::from(format.fps * 600));
            work.set_types(format)?;
            let about = work.transform.GetOutputStreamInfo(0)?;
            work.own_memory = about.dwFlags & MFT_OUTPUT_STREAM_PROVIDES_SAMPLES.0 as u32 != 0;
            work.output_size = about.cbSize.max(format.width * format.height * 3 / 2);
            work.transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0)?;
            work.transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0)?;
            work.read_header();
            Ok(work)
        }
    }

    fn set(&self, option: &windows::core::GUID, value: VARIANT) -> bool {
        self.options.as_ref().is_some_and(|o| {
            // SAFETY: both only for the time of the call.
            unsafe { o.SetValue(option, &value) }.is_ok()
        })
    }

    /// A frame may be larger than the others only by what the network carries in [`BURST`]: a window
    /// moved over the screen changes a half of it at once, and by default a card spends a whole
    /// second of the speed on it, so everything after it is late.
    fn set_speed(&self, bits: u32) {
        self.set(&CODECAPI_AVEncCommonMeanBitRate, VARIANT::from(bits));
        // In bytes.
        let burst = u64::from(bits) / 8 * BURST.as_millis() as u64 / 1000;
        self.set(&CODECAPI_AVEncCommonBufferSize, VARIANT::from(burst as u32));
    }

    /// The output is set before the input: encoders ask for this order.
    fn set_types(&self, format: Format) -> windows::core::Result<()> {
        let pair = |a: u32, b: u32| u64::from(a) << 32 | u64::from(b);
        let base = |kind| {
            // SAFETY: a new object.
            unsafe {
                let t = MFCreateMediaType()?;
                t.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Video)?;
                t.SetGUID(&MF_MT_SUBTYPE, kind)?;
                t.SetUINT64(&MF_MT_FRAME_SIZE, pair(format.width, format.height))?;
                t.SetUINT64(&MF_MT_FRAME_RATE, pair(format.fps, 1))?;
                t.SetUINT64(&MF_MT_PIXEL_ASPECT_RATIO, pair(1, 1))?;
                t.SetUINT32(&MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive.0 as u32)?;
                Ok::<_, windows::core::Error>(t)
            }
        };
        // SAFETY: the types live until the end of the calls.
        unsafe {
            let output = base(&MFVideoFormat_H264)?;
            output.SetUINT32(&MF_MT_AVG_BITRATE, format.bits)?;
            // The best of what every viewer can show.
            output.SetUINT32(&MF_MT_MPEG2_PROFILE, eAVEncH264VProfile_High.0 as u32)?;
            if self.transform.SetOutputType(0, &output, 0).is_err() {
                output.SetUINT32(&MF_MT_MPEG2_PROFILE, eAVEncH264VProfile_Main.0 as u32)?;
                self.transform.SetOutputType(0, &output, 0)?;
            }
            self.transform
                .SetInputType(0, &base(&MFVideoFormat_NV12)?, 0)
        }
    }

    /// Some encoders give the parameters apart from the frames.
    fn read_header(&mut self) {
        // SAFETY: the memory is ours and as long as the system said.
        unsafe {
            let Ok(kind) = self.transform.GetOutputCurrentType(0) else {
                return;
            };
            let Ok(size) = kind.GetBlobSize(&MF_MT_MPEG_SEQUENCE_HEADER) else {
                return;
            };
            let mut bytes = vec![0; size as usize];
            if kind
                .GetBlob(&MF_MT_MPEG_SEQUENCE_HEADER, &mut bytes, None)
                .is_ok()
            {
                keep_header(&bytes, &mut self.header);
            }
        }
    }

    fn encode(&mut self, frame: Frame) -> windows::core::Result<(Vec<u8>, bool)> {
        // SAFETY: usual calls of Media Foundation.
        unsafe {
            if frame.bits != self.bits {
                self.bits = frame.bits;
                self.set_speed(frame.bits);
            }
            if frame.key {
                self.set(&CODECAPI_AVEncVideoForceKeyFrame, VARIANT::from(1u32));
            }
            let sample = MFCreateSample()?;
            sample.AddBuffer(&frame.picture)?;
            sample.SetSampleTime(frame.time)?;
            sample.SetSampleDuration(self.duration)?;
            while self.events.is_some() && self.wanted == 0 {
                self.wait()?;
            }
            self.transform.ProcessInput(0, &sample, 0)?;
            self.wanted = self.wanted.saturating_sub(1);
            loop {
                while self.events.is_some() && !self.wait()? {}
                if let Some(sample) = self.output()? {
                    let raw = bytes_of(&sample)?;
                    keep_header(&raw, &mut self.header);
                    let mut out = Vec::with_capacity(raw.len() + self.header.len() + 16);
                    let key = clean(&raw, &self.header, &mut out);
                    return Ok((out, key));
                }
            }
        }
    }

    /// Waits for the next event; `true`: a frame is ready.
    unsafe fn wait(&mut self) -> windows::core::Result<bool> {
        let Some(events) = &self.events else {
            return Ok(true);
        };
        // SAFETY: the thread may wait here, WebRTC looks at the time itself.
        let kind = unsafe { events.GetEvent(MF_EVENT_FLAG_NONE)?.GetType()? };
        if kind == METransformNeedInput.0 as u32 {
            self.wanted += 1;
        }
        Ok(kind == METransformHaveOutput.0 as u32)
    }

    /// `None`: the encoder has changed its format and gives the frame again.
    unsafe fn output(&mut self) -> windows::core::Result<Option<IMFSample>> {
        // SAFETY: the references that the encoder puts into the structure are taken out of it.
        unsafe {
            let mut own = None;
            if !self.own_memory {
                let sample = MFCreateSample()?;
                sample.AddBuffer(&MFCreateMemoryBuffer(self.output_size)?)?;
                own = Some(sample);
            }
            let mut buffers = [MFT_OUTPUT_DATA_BUFFER {
                pSample: ManuallyDrop::new(own),
                ..Default::default()
            }];
            let mut status = 0;
            let done = self.transform.ProcessOutput(0, &mut buffers, &mut status);
            let [buffer] = buffers;
            let sample = ManuallyDrop::into_inner(buffer.pSample);
            drop(ManuallyDrop::into_inner(buffer.pEvents));
            match done {
                Ok(()) => sample.map(Some).ok_or(MF_E_NOT_FOUND.into()),
                Err(e) if e.code() == MF_E_TRANSFORM_STREAM_CHANGE => {
                    let kind = self.transform.GetOutputAvailableType(0, 0)?;
                    self.transform.SetOutputType(0, &kind, 0)?;
                    self.read_header();
                    Ok(None)
                }
                Err(e) => Err(e),
            }
        }
    }
}

impl Drop for Work {
    fn drop(&mut self) {
        // SAFETY: the end of the work with the encoder; it also frees the session in the driver.
        unsafe {
            let _ = self
                .transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_END_OF_STREAM, 0);
            let _ = self.transform.ProcessMessage(MFT_MESSAGE_COMMAND_FLUSH, 0);
            if self.events.is_some()
                && let Ok(off) = self.transform.cast::<IMFShutdown>()
            {
                let _ = off.Shutdown();
            }
        }
    }
}

fn bytes_of(sample: &IMFSample) -> windows::core::Result<Vec<u8>> {
    // SAFETY: the memory is locked for the time of copying.
    unsafe {
        let buffer = sample.ConvertToContiguousBuffer()?;
        let mut start = std::ptr::null_mut();
        let mut len = 0;
        buffer.Lock(&mut start, None, Some(&mut len))?;
        let bytes = std::slice::from_raw_parts(start, len as usize).to_vec();
        buffer.Unlock()?;
        Ok(bytes)
    }
}

/// An encoder seen from WebRTC.
struct Encoder {
    /// Closing it ends the thread.
    frames: Sender<Frame>,
    ready: Receiver<Encoded>,
    format: Format,
    rate: Rate,
    started: Instant,
    /// The first frame is a key one anyway.
    fresh: bool,
    key: bool,
    /// The last frame: WebRTC copies it before it asks for another one.
    out: Vec<u8>,
    size: i32,
    /// Milliseconds for a frame, smoothed.
    spent: f64,
}

impl Encoder {
    fn start(name: &str, format: Format) -> Result<Self, String> {
        let (frames, incoming) = channel::<Frame>();
        let (outgoing, ready) = channel::<Encoded>();
        let name = name.to_owned();
        std::thread::Builder::new()
            .name("video card encoder".into())
            .spawn(move || {
                let mut work = match Work::open(&name, format) {
                    Ok(work) => work,
                    Err(e) => {
                        let _ = outgoing.send(Err(format!("does not open: {e}")));
                        return;
                    }
                };
                for frame in incoming {
                    let done = work.encode(frame).map_err(|e| e.to_string());
                    if outgoing.send(done).is_err() {
                        break;
                    }
                }
            })
            .map_err(|e| e.to_string())?;
        Ok(Self {
            frames,
            ready,
            format,
            rate: Rate::new(format.bits, f64::from(format.fps)),
            started: Instant::now(),
            fresh: true,
            key: false,
            out: Vec::new(),
            size: 0,
            spent: 0.0,
        })
    }

    /// Compresses one picture into `out`; `true`: a key frame. `fill` writes the picture (NV12).
    fn encode(&mut self, fill: impl FnOnce(&mut [u8])) -> Result<bool, String> {
        let started = Instant::now();
        let size = self.format.width * self.format.height * 3 / 2;
        // SAFETY: the memory is locked for the time of writing and is as long as asked for.
        let picture = unsafe {
            (|| {
                let buffer = MFCreateMemoryBuffer(size)?;
                let mut start = std::ptr::null_mut();
                buffer.Lock(&mut start, None, None)?;
                fill(std::slice::from_raw_parts_mut(start, size as usize));
                buffer.Unlock()?;
                buffer.SetCurrentLength(size)?;
                Ok::<_, windows::core::Error>(buffer)
            })()
        }
        .map_err(|e| e.to_string())?;
        let frame = Frame {
            picture,
            time: (self.started.elapsed().as_nanos() / 100) as i64,
            key: std::mem::take(&mut self.key) && !self.fresh,
            bits: self.rate.ask(),
        };
        let wait = if self.fresh { START } else { FRAME };
        self.fresh = false;
        // If the thread is gone, it has left the reason.
        let _ = self.frames.send(frame);
        let key;
        (self.out, key) = match self.ready.recv_timeout(wait) {
            Ok(done) => done?,
            Err(_) => return Err("does not answer".into()),
        };
        if self.out.is_empty() {
            return Err("gives nothing".into());
        }
        let now = Instant::now();
        self.rate
            .count((now - self.started).as_secs_f64(), self.out.len());
        let spent = (now - started).as_secs_f64() * 1000.0;
        self.spent += (spent - self.spent) * if self.spent == 0.0 { 1.0 } else { 0.05 };
        Ok(key)
    }
}

// --- Instead of OpenH264 ---

/// `SEncParamExt`, its beginning.
#[repr(C)]
struct Params {
    usage: i32,
    width: i32,
    height: i32,
    bits: i32,
    control: i32,
    fps: f32,
}

/// `SSourcePicture`.
#[repr(C)]
struct Picture {
    format: i32,
    strides: [i32; 4],
    planes: [*const u8; 4],
    width: i32,
    height: i32,
    time: i64,
}

/// `SLayerBSInfo`, OpenH264 2.6: the last field is new there.
#[repr(C)]
struct Layer {
    temporal: u8,
    spatial: u8,
    quality: u8,
    frame: i32,
    kind: u8,
    sequence: i32,
    pieces: i32,
    lengths: *const i32,
    bytes: *const u8,
    noise: [f32; 3],
}

/// `SFrameBSInfo`. WebRTC gives it filled with zeros.
#[repr(C)]
struct Info {
    count: i32,
    layers: [Layer; 128],
    kind: i32,
    size: i32,
    time: i64,
}

/// The sizes that this WebRTC itself uses (looked up in its code).
const _: () = assert!(size_of::<Layer>() == 56 && size_of::<Info>() == 0x1c18);
const _: () = assert!(offset_of!(Info, kind) == 7176);

/// `EVideoFrameType`.
const KEY_FRAME: i32 = 1;
const USUAL_FRAME: i32 = 3;
/// `ENCODER_OPTION_BITRATE`.
const BITRATE: i32 = 5;

type InitializeExt = unsafe extern "system" fn(*mut c_void, *const Params) -> i32;
type Uninitialize = unsafe extern "system" fn(*mut c_void) -> i32;
type EncodeFrame = unsafe extern "system" fn(*mut c_void, *const Picture, *mut Info) -> i32;
type ForceIntraFrame = unsafe extern "system" fn(*mut c_void, bool, i32) -> i32;
type SetOption = unsafe extern "system" fn(*mut c_void, i32, *mut c_void) -> i32;

/// The methods of OpenH264 itself.
struct Original {
    initialize: InitializeExt,
    uninitialize: Uninitialize,
    encode: EncodeFrame,
    force_key: ForceIntraFrame,
    set_option: SetOption,
}

static ORIGINAL: OnceLock<Original> = OnceLock::new();

/// The encoder that works here.
static HARDWARE: OnceLock<Option<String>> = OnceLock::new();
static STATE: Mutex<State> = Mutex::new(State {
    text: String::new(),
    failures: 0,
});

struct State {
    text: String,
    failures: u32,
}

type Encoders = HashMap<usize, Arc<Mutex<Encoder>>>;

/// Encoders by the OpenH264 object they stand in for.
fn encoders() -> MutexGuard<'static, Encoders> {
    static ALL: OnceLock<Mutex<Encoders>> = OnceLock::new();
    lock(ALL.get_or_init(Mutex::default))
}

fn encoder(this: *mut c_void) -> Option<Arc<Mutex<Encoder>>> {
    encoders().get(&(this as usize)).cloned()
}

fn say(text: String) {
    lock(&STATE).text = text;
}

fn give_up(what: &str) {
    let mut state = lock(&STATE);
    state.failures += 1;
    state.text = format!("on the processor: the card {what}");
}

pub fn state() -> String {
    lock(&STATE).text.clone()
}

pub fn hardware() -> Option<String> {
    let found = HARDWARE.get_or_init(|| match choose().and_then(connect) {
        Ok(name) => Some(name),
        Err(e) => {
            say(format!("on the processor: {e}"));
            None
        }
    });
    let working = lock(&STATE).failures < FAILURES;
    found.clone().filter(|_| working)
}

/// The first encoder that really compresses a few frames.
fn choose() -> Result<String, String> {
    let names = std::thread::spawn(|| {
        // SAFETY: the start of COM and Media Foundation for this thread.
        unsafe {
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            MFStartup(MF_VERSION, MFSTARTUP_LITE).map_err(|e| e.to_string())?;
        }
        let found = installed().map_err(|e| e.to_string())?;
        Ok::<_, String>(found.into_iter().map(|(name, _)| name).collect::<Vec<_>>())
    })
    .join()
    .map_err(|_| "the list of encoders fails")??;
    let mut why = String::from("no encoder of a video card");
    for name in names {
        let format = Format {
            width: 1280,
            height: 720,
            fps: 60,
            bits: 4_000_000,
        };
        let tried = Encoder::start(&name, format).and_then(|mut e| {
            for i in 0..4u8 {
                let key = e.encode(|picture| picture.fill(100 + i * 20))?;
                if key != (i == 0) {
                    return Err("mixes up key frames".into());
                }
            }
            e.key = true;
            match e.encode(|picture| picture.fill(90))? {
                true => Ok(()),
                false => Err("gives no key frame when asked".into()),
            }
        });
        match tried {
            Ok(()) => return Ok(name),
            Err(e) => why = format!("{name} {e}"),
        }
    }
    Err(why)
}

/// Puts our methods into the table of OpenH264.
fn connect(name: String) -> Result<String, String> {
    // SAFETY: the library is loaded for good together with the plugin; its size stands in its own
    // header.
    let (base, image) = unsafe {
        let library = GetModuleHandleW(w!("libwebrtc.dll")).map_err(|e| e.to_string())?;
        let base = library.0.cast::<u8>();
        let pe = base.add(base.add(0x3c).cast::<u32>().read_unaligned() as usize);
        let size = pe.add(24 + 56).cast::<u32>().read_unaligned() as usize;
        (base, std::slice::from_raw_parts(base, size))
    };
    let at = table::find_table(image, base as usize).ok_or("the library is not known")?;
    // SAFETY: the table was recognised by the strings of its methods, and the signatures come from
    // `codec_api.h`. A pointer is written at once, so a call from another thread gets either method,
    // and each of ours can stand in for its own one at any moment.
    unsafe {
        let table = base.add(at).cast::<*const c_void>();
        let method = |slot| table.add(slot).read();
        let original = Original {
            initialize: std::mem::transmute::<*const c_void, InitializeExt>(method(
                table::INITIALIZE_EXT,
            )),
            uninitialize: std::mem::transmute::<*const c_void, Uninitialize>(method(
                table::UNINITIALIZE,
            )),
            encode: std::mem::transmute::<*const c_void, EncodeFrame>(method(table::ENCODE_FRAME)),
            force_key: std::mem::transmute::<*const c_void, ForceIntraFrame>(method(
                table::FORCE_INTRA_FRAME,
            )),
            set_option: std::mem::transmute::<*const c_void, SetOption>(method(table::SET_OPTION)),
        };
        // Our methods look for the original ones, so those are kept first.
        ORIGINAL.set(original).map_err(|_| "connected already")?;
        let ours = [
            (table::INITIALIZE_EXT, initialize as *const c_void),
            (table::UNINITIALIZE, uninitialize as *const c_void),
            (table::ENCODE_FRAME, encode as *const c_void),
            (table::FORCE_INTRA_FRAME, force_key as *const c_void),
            (table::SET_OPTION, set_option as *const c_void),
        ];
        let size = 8 * (table::SET_OPTION + 1);
        let mut before = PAGE_PROTECTION_FLAGS::default();
        VirtualProtect(table.cast(), size, PAGE_READWRITE, &mut before)
            .map_err(|e| e.to_string())?;
        for (slot, ours) in ours {
            table.add(slot).write_volatile(ours);
        }
        let _ = VirtualProtect(table.cast(), size, before, &mut before);
    }
    say(format!("{name}, ready"));
    Ok(name)
}

/// Stands in the table only after the original methods are kept.
fn original() -> &'static Original {
    ORIGINAL.get().expect("kept before the table is changed")
}

/// OpenH264 is made ready as well: it takes over if the card fails.
unsafe extern "system" fn initialize(this: *mut c_void, params: *const Params) -> i32 {
    // SAFETY: the parameters live until the end of the call.
    let done = unsafe { (original().initialize)(this, params) };
    let Some(params) = (unsafe { params.as_ref() }) else {
        return done;
    };
    let even = params.width % 2 == 0 && params.height % 2 == 0;
    if done != 0 || !even || params.width.saturating_mul(params.height) < SMALL {
        return done;
    }
    // Nothing is tried here: it could take seconds.
    let working = lock(&STATE).failures < FAILURES;
    let Some(name) = HARDWARE.get().and_then(Option::as_ref).filter(|_| working) else {
        return done;
    };
    let format = Format {
        width: params.width.unsigned_abs(),
        height: params.height.unsigned_abs(),
        fps: (params.fps.round() as u32).clamp(1, 240),
        bits: params.bits.max(50_000).unsigned_abs(),
    };
    match Encoder::start(name, format) {
        Ok(encoder) => {
            encoders().insert(this as usize, Arc::new(Mutex::new(encoder)));
        }
        Err(e) => give_up(&e),
    }
    done
}

unsafe extern "system" fn uninitialize(this: *mut c_void) -> i32 {
    encoders().remove(&(this as usize));
    // SAFETY: the same object goes to its own method.
    unsafe { (original().uninitialize)(this) }
}

unsafe extern "system" fn force_key(this: *mut c_void, key: bool, layer: i32) -> i32 {
    if let Some(encoder) = encoder(this) {
        lock(&encoder).key |= key;
    }
    // SAFETY: the same object goes to its own method.
    unsafe { (original().force_key)(this, key, layer) }
}

unsafe extern "system" fn set_option(this: *mut c_void, option: i32, value: *mut c_void) -> i32 {
    if option == BITRATE
        && !value.is_null()
        && let Some(encoder) = encoder(this)
    {
        // SAFETY: `SBitrateInfo`: a layer and its bits per second.
        let bits = unsafe { *value.cast::<i32>().add(1) };
        lock(&encoder)
            .rate
            .set_target(bits.max(50_000).unsigned_abs());
    }
    // SAFETY: the same object goes to its own method.
    unsafe { (original().set_option)(this, option, value) }
}

unsafe extern "system" fn encode(
    this: *mut c_void,
    picture: *const Picture,
    info: *mut Info,
) -> i32 {
    if let Some(encoder) = encoder(this) {
        // SAFETY: WebRTC gives both for the time of the call.
        let done = unsafe {
            match (picture.as_ref(), info.as_mut()) {
                (Some(picture), Some(info)) => on_card(&mut lock(&encoder), picture, info),
                _ => Err("got no picture".into()),
            }
        };
        match done {
            Ok(()) => return 0,
            Err(e) => {
                encoders().remove(&(this as usize));
                give_up(&e);
            }
        }
    }
    // The first frame that OpenH264 gets is a key one, so viewers go on from it.
    // SAFETY: the same object goes to its own method.
    unsafe { (original().encode)(this, picture, info) }
}

/// # Safety `picture` points at three live planes (I420).
unsafe fn on_card(encoder: &mut Encoder, picture: &Picture, info: &mut Info) -> Result<(), String> {
    let (width, height) = (
        encoder.format.width as usize,
        encoder.format.height as usize,
    );
    if picture.width.unsigned_abs() as usize != width
        || picture.height.unsigned_abs() as usize != height
    {
        return Err("got a picture of another size".into());
    }
    let plane = |n: usize, width: usize, height: usize| {
        let stride = picture.strides[n].unsigned_abs() as usize;
        if stride < width || picture.planes[n].is_null() {
            return Err("got a strange picture");
        }
        // SAFETY: the last row may end right after its last point.
        let bytes =
            unsafe { std::slice::from_raw_parts(picture.planes[n], stride * (height - 1) + width) };
        Ok((bytes, stride))
    };
    let y = plane(0, width, height)?;
    let u = plane(1, width / 2, height / 2)?;
    let v = plane(2, width / 2, height / 2)?;
    let key = encoder.encode(|to| to_nv12(y, u, v, width, height, to))?;
    encoder.size = encoder.out.len() as i32;
    info.count = 1;
    let layer = &mut info.layers[0];
    layer.pieces = 1;
    layer.lengths = &encoder.size;
    layer.bytes = encoder.out.as_ptr();
    layer.kind = 1;
    layer.frame = if key { KEY_FRAME } else { USUAL_FRAME };
    info.kind = layer.frame;
    info.size = encoder.size;
    info.time = picture.time;
    if let Some(name) = HARDWARE.get().and_then(Option::as_ref) {
        say(format!("{name}, {:.1} ms", encoder.spent));
    }
    Ok(())
}
