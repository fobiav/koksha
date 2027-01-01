//! The encoder of the video card through Media Foundation.
//!
//! An encoder lives in its own thread, and WebRTC waits for each frame: if a driver hangs, only that
//! thread is lost, and the frame is compressed on the processor.

use std::mem::ManuallyDrop;
use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use windows::Win32::Media::MediaFoundation::*;
use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx, CoTaskMemFree};
use windows::Win32::System::Variant::VARIANT;
use windows::core::{GUID, Interface, PWSTR};

use super::stream::{Plane, Rate, to_nv12};
use super::{obu, stream};

/// The first frame starts the driver.
const START: Duration = Duration::from_secs(2);
/// Then a frame takes milliseconds; more than this means that the driver hangs.
const FRAME: Duration = Duration::from_millis(500);
/// How long one frame may be on its way: what a card may spend on it above the speed.
const BURST: Duration = Duration::from_millis(100);

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Codec {
    H264,
    Av1,
}

impl Codec {
    /// The names are the ones of WebRTC.
    pub const fn name(self) -> &'static str {
        match self {
            Self::H264 => "H264",
            Self::Av1 => "AV1",
        }
    }

    const fn subtype(self) -> GUID {
        match self {
            Self::H264 => MFVideoFormat_H264,
            Self::Av1 => MFVideoFormat_AV1,
        }
    }

    /// From the best one; every viewer can show each of them.
    const fn profiles(self) -> &'static [i32] {
        match self {
            Self::H264 => &[eAVEncH264VProfile_High.0, eAVEncH264VProfile_Main.0],
            Self::Av1 => &[eAVEncAV1VProfile_Main_420_8.0],
        }
    }

    /// See [`stream::clean`] and [`obu::clean`].
    fn clean(self, frame: &[u8], header: &[u8], out: &mut Vec<u8>) -> bool {
        match self {
            Self::H264 => stream::clean(frame, header, out),
            Self::Av1 => obu::clean(frame, header, out),
        }
    }

    fn keep_header(self, frame: &[u8], header: &mut Vec<u8>) {
        match self {
            Self::H264 => stream::keep_header(frame, header),
            Self::Av1 => obu::keep_header(frame, header),
        }
    }
}

#[derive(Clone, Copy)]
pub struct Format {
    pub codec: Codec,
    pub width: u32,
    pub height: u32,
    pub fps: u32,
    pub bits: u32,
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

/// A compressed frame.
#[derive(Default)]
pub struct Encoded {
    pub bytes: Vec<u8>,
    pub key: bool,
    /// How coarse the picture is, in numbers of the codec, if the card tells it.
    pub quantizer: Option<u32>,
}

/// Encoders of video cards in the order in which to try them. `KOKSHA_ENCODER=system` adds the ones
/// that work on the processor: for a check on a computer without a video card.
fn installed(codec: Codec) -> windows::core::Result<Vec<(String, IMFActivate)>> {
    let mut flags = MFT_ENUM_FLAG_HARDWARE | MFT_ENUM_FLAG_SORTANDFILTER;
    if std::env::var_os("KOKSHA_ENCODER").is_some_and(|v| v == "system") {
        flags |= MFT_ENUM_FLAG_SYNCMFT;
    }
    let output = MFT_REGISTER_TYPE_INFO {
        guidMajorType: MFMediaType_Video,
        guidSubtype: codec.subtype(),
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
    codec: Codec,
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
            let (_, activate) = installed(format.codec)?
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
                codec: format.codec,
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
        let base = |kind: GUID| {
            // SAFETY: a new object.
            unsafe {
                let t = MFCreateMediaType()?;
                t.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Video)?;
                t.SetGUID(&MF_MT_SUBTYPE, &kind)?;
                t.SetUINT64(&MF_MT_FRAME_SIZE, pair(format.width, format.height))?;
                t.SetUINT64(&MF_MT_FRAME_RATE, pair(format.fps, 1))?;
                t.SetUINT64(&MF_MT_PIXEL_ASPECT_RATIO, pair(1, 1))?;
                t.SetUINT32(&MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive.0 as u32)?;
                Ok::<_, windows::core::Error>(t)
            }
        };
        // SAFETY: the types live until the end of the calls.
        unsafe {
            let output = base(format.codec.subtype())?;
            output.SetUINT32(&MF_MT_AVG_BITRATE, format.bits)?;
            let mut set = Err(MF_E_INVALIDMEDIATYPE.into());
            for &profile in format.codec.profiles() {
                output.SetUINT32(&MF_MT_VIDEO_PROFILE, profile as u32)?;
                set = self.transform.SetOutputType(0, &output, 0);
                if set.is_ok() {
                    break;
                }
            }
            set?;
            self.transform
                .SetInputType(0, &base(MFVideoFormat_NV12)?, 0)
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
                self.codec.keep_header(&bytes, &mut self.header);
            }
        }
    }

    fn encode(&mut self, frame: Frame) -> windows::core::Result<Encoded> {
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
                    self.codec.keep_header(&raw, &mut self.header);
                    let mut bytes = Vec::with_capacity(raw.len() + self.header.len() + 16);
                    let key = self.codec.clean(&raw, &self.header, &mut bytes);
                    // The low half is the average of the frame.
                    let quantizer = sample.GetUINT64(&MFSampleExtension_VideoEncodeQP).ok();
                    return Ok(Encoded {
                        bytes,
                        key,
                        quantizer: quantizer.map(|q| q as u32 & 0xffff),
                    });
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
pub struct Encoder {
    /// Closing it ends the thread.
    frames: Sender<Frame>,
    ready: Receiver<Result<Encoded, String>>,
    pub format: Format,
    pub rate: Rate,
    started: Instant,
    /// The first frame is a key one anyway.
    fresh: bool,
    /// The next one has to be a key frame.
    pub key: bool,
    /// The last frame: WebRTC copies it before it asks for another one.
    pub out: Encoded,
    /// Milliseconds for a frame, smoothed.
    pub spent: f64,
}

impl Encoder {
    pub fn start(name: &str, format: Format) -> Result<Self, String> {
        let (frames, incoming) = channel::<Frame>();
        let (outgoing, ready) = channel::<Result<Encoded, String>>();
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
            out: Encoded::default(),
            spent: 0.0,
        })
    }

    /// Compresses a picture of three planes (I420) of the size `width`×`height` into [`Self::out`].
    pub fn encode_planes(
        &mut self,
        [y, u, v]: [Plane; 3],
        (width, height): (u32, u32),
    ) -> Result<(), String> {
        if (width, height) != (self.format.width, self.format.height) {
            return Err("got a picture of another size".into());
        }
        let (width, height) = (width as usize, height as usize);
        self.encode(|to| to_nv12(y, u, v, width, height, to))
    }

    /// Compresses one picture into [`Self::out`]. `fill` writes the picture (NV12).
    fn encode(&mut self, fill: impl FnOnce(&mut [u8])) -> Result<(), String> {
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
        self.out = match self.ready.recv_timeout(wait) {
            Ok(done) => done?,
            Err(_) => return Err("does not answer".into()),
        };
        if self.out.bytes.is_empty() {
            return Err("gives nothing".into());
        }
        let now = Instant::now();
        self.rate
            .count((now - self.started).as_secs_f64(), self.out.bytes.len());
        let spent = (now - started).as_secs_f64() * 1000.0;
        self.spent += (spent - self.spent) * if self.spent == 0.0 { 1.0 } else { 0.05 };
        Ok(())
    }
}

/// The first encoder that really compresses a few frames.
pub fn choose(codec: Codec) -> Result<String, String> {
    let names = std::thread::spawn(move || {
        // SAFETY: the start of COM and Media Foundation for this thread.
        unsafe {
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            MFStartup(MF_VERSION, MFSTARTUP_LITE).map_err(|e| e.to_string())?;
        }
        let found = installed(codec).map_err(|e| e.to_string())?;
        Ok::<_, String>(found.into_iter().map(|(name, _)| name).collect::<Vec<_>>())
    })
    .join()
    .map_err(|_| "the list of encoders fails")??;
    let mut why = String::from("no encoder of a video card");
    for name in names {
        let format = Format {
            codec,
            width: 1280,
            height: 720,
            fps: 60,
            bits: 4_000_000,
        };
        let tried = Encoder::start(&name, format).and_then(|mut e| {
            for i in 0..4u8 {
                e.encode(|picture| picture.fill(100 + i * 20))?;
                if e.out.key != (i == 0) {
                    return Err("mixes up key frames".into());
                }
            }
            e.key = true;
            e.encode(|picture| picture.fill(90))?;
            if e.out.key {
                Ok(())
            } else {
                Err("gives no key frame when asked".into())
            }
        });
        match tried {
            Ok(()) => return Ok(name),
            Err(e) => why = format!("{name} {e}"),
        }
    }
    Err(why)
}
