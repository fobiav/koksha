//! A decoder of the video card through Media Foundation. It lives in its own thread, and WebRTC
//! waits for each picture: if a driver hangs, only that thread is lost.

use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use windows::Win32::Foundation::HMODULE;
use windows::Win32::Graphics::Direct3D::D3D_DRIVER_TYPE_HARDWARE;
use windows::Win32::Graphics::Direct3D11::*;
use windows::Win32::Graphics::Dxgi::Common::DXGI_FORMAT_NV12;
use windows::Win32::Media::MediaFoundation::*;
use windows::Win32::System::Com::{COINIT_MULTITHREADED, CoInitializeEx, CoTaskMemFree};
use windows::core::{GUID, Interface};

/// The first picture starts the driver.
const START: Duration = Duration::from_secs(2);
/// Then a picture takes milliseconds; more than this means that the driver hangs.
const PICTURE: Duration = Duration::from_millis(500);

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Codec {
    H264,
    Vp9,
}

impl Codec {
    pub const ALL: [Self; 2] = [Self::H264, Self::Vp9];

    pub const fn name(self) -> &'static str {
        match self {
            Self::H264 => "H264",
            Self::Vp9 => "VP9",
        }
    }

    const fn subtype(self) -> GUID {
        match self {
            Self::H264 => MFVideoFormat_H264,
            Self::Vp9 => MFVideoFormat_VP90,
        }
    }

    /// How the driver names it.
    const fn profile(self) -> GUID {
        match self {
            Self::H264 => D3D11_DECODER_PROFILE_H264_VLD_NOFGT,
            Self::Vp9 => D3D11_DECODER_PROFILE_VP9_VLD_PROFILE0,
        }
    }
}

/// `KOKSHA_DECODER=system` allows decoders that work on the processor: for a check on a computer
/// without a video card.
fn system_allowed() -> bool {
    std::env::var_os("KOKSHA_DECODER").is_some_and(|v| v == "system")
}

/// A decoded picture: brightness, then colours in pairs (NV12), without gaps between rows.
#[derive(Default)]
pub struct Picture {
    pub width: usize,
    pub height: usize,
    pub bytes: Vec<u8>,
}

/// A compressed frame for the thread.
struct Frame {
    bytes: Vec<u8>,
    /// The size of the picture, if this is a key frame.
    size: Option<(u32, u32)>,
    /// The previous picture: its memory is used again.
    spent: Picture,
}

type Answer = (Result<Picture, String>, Vec<u8>);

/// The decoder of one stream, seen from WebRTC.
pub struct Card {
    /// Closing it ends the thread.
    frames: Sender<Frame>,
    ready: Receiver<Answer>,
    fresh: bool,
    spare: Vec<u8>,
    pub picture: Picture,
    /// Milliseconds for a picture, smoothed.
    pub spent: f64,
}

impl Card {
    pub fn start(codec: Codec) -> Result<Self, String> {
        let (frames, incoming) = channel::<Frame>();
        let (outgoing, ready) = channel::<Answer>();
        std::thread::Builder::new()
            .name("video card decoder".into())
            .spawn(move || {
                let mut work = None;
                for mut frame in incoming {
                    let done = match &mut work {
                        Some(work) => Ok(work),
                        // Opened by the first frame: its time is given for that too.
                        None => Work::open(codec, frame.size.unwrap_or((1920, 1080)))
                            .map(|opened| work.insert(opened)),
                    }
                    .and_then(|work: &mut Work| {
                        work.decode(&frame.bytes, frame.size, &mut frame.spent)
                    });
                    let answer = match done {
                        Ok(()) => Ok(frame.spent),
                        Err(e) => Err(e.to_string()),
                    };
                    if outgoing.send((answer, frame.bytes)).is_err() {
                        break;
                    }
                }
            })
            .map_err(|e| e.to_string())?;
        Ok(Self {
            frames,
            ready,
            fresh: true,
            spare: Vec::new(),
            picture: Picture::default(),
            spent: 0.0,
        })
    }

    /// Decodes one frame into [`Self::picture`]. `size`: of a key frame.
    pub fn decode(&mut self, frame: &[u8], size: Option<(u32, u32)>) -> Result<(), String> {
        let started = Instant::now();
        let mut bytes = std::mem::take(&mut self.spare);
        bytes.clear();
        bytes.extend_from_slice(frame);
        let wait = if self.fresh { START } else { PICTURE };
        // If the thread is gone, there is no answer either.
        let _ = self.frames.send(Frame {
            bytes,
            size,
            spent: std::mem::take(&mut self.picture),
        });
        let Ok((done, spare)) = self.ready.recv_timeout(wait) else {
            return Err("does not answer".into());
        };
        self.fresh = false;
        self.spare = spare;
        self.picture = done?;
        let spent = started.elapsed().as_secs_f64() * 1000.0;
        self.spent += (spent - self.spent) * if self.spent == 0.0 { 1.0 } else { 0.05 };
        Ok(())
    }
}

/// What of [`Codec::ALL`] the card decodes. To be called in a thread of its own.
pub fn supported() -> Vec<Codec> {
    // SAFETY: the start of COM and Media Foundation for this thread.
    unsafe {
        let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
        if MFStartup(MF_VERSION, MFSTARTUP_LITE).is_err() {
            return Vec::new();
        }
    }
    let device = Device::open();
    Codec::ALL
        .into_iter()
        .filter(|&codec| {
            let card = device
                .as_ref()
                .is_ok_and(|d| d.decodes(codec, (1920, 1080)));
            (card || system_allowed()) && installed(codec).is_ok_and(|list| !list.is_empty())
        })
        .collect()
}

/// Decoders of the system for a codec. They are ordinary ones that hand the work over to the card.
fn installed(codec: Codec) -> windows::core::Result<Vec<IMFActivate>> {
    let input = MFT_REGISTER_TYPE_INFO {
        guidMajorType: MFMediaType_Video,
        guidSubtype: codec.subtype(),
    };
    let mut list: *mut Option<IMFActivate> = std::ptr::null_mut();
    let mut count = 0;
    // SAFETY: the system gives a list of `count` counted references, which are taken out of it, and
    // the list itself is freed.
    unsafe {
        MFTEnumEx(
            MFT_CATEGORY_VIDEO_DECODER,
            MFT_ENUM_FLAG_SYNCMFT | MFT_ENUM_FLAG_SORTANDFILTER,
            Some(&input),
            None,
            &mut list,
            &mut count,
        )?;
        let found = (0..count as usize)
            .filter_map(|i| (*list.add(i)).take())
            .collect();
        CoTaskMemFree(Some(list.cast()));
        Ok(found)
    }
}

/// The video card that draws the screen.
struct Device {
    device: ID3D11Device,
    context: ID3D11DeviceContext,
}

impl Device {
    fn open() -> windows::core::Result<Self> {
        let (mut device, mut context) = (None, None);
        // SAFETY: both references are given by the system and checked.
        unsafe {
            D3D11CreateDevice(
                None,
                D3D_DRIVER_TYPE_HARDWARE,
                HMODULE::default(),
                D3D11_CREATE_DEVICE_VIDEO_SUPPORT | D3D11_CREATE_DEVICE_BGRA_SUPPORT,
                None,
                D3D11_SDK_VERSION,
                Some(&mut device),
                None,
                Some(&mut context),
            )?;
        }
        let device = device.ok_or(MF_E_NOT_FOUND)?;
        // The decoder works with the device from threads of its own.
        // SAFETY: a setting of a live object.
        let _ = unsafe {
            device
                .cast::<ID3D11Multithread>()?
                .SetMultithreadProtected(true)
        };
        Ok(Self {
            device,
            context: context.ok_or(MF_E_NOT_FOUND)?,
        })
    }

    fn decodes(&self, codec: Codec, (width, height): (u32, u32)) -> bool {
        let profile = codec.profile();
        let about = D3D11_VIDEO_DECODER_DESC {
            Guid: profile,
            SampleWidth: width,
            SampleHeight: height,
            OutputFormat: DXGI_FORMAT_NV12,
        };
        self.device.cast::<ID3D11VideoDevice>().is_ok_and(|video| {
            // SAFETY: questions to a live object.
            unsafe {
                video
                    .CheckVideoDecoderFormat(&profile, DXGI_FORMAT_NV12)
                    .is_ok_and(|yes| yes.as_bool())
                    && video
                        .GetVideoDecoderConfigCount(&about)
                        .is_ok_and(|count| count > 0)
            }
        })
    }
}

/// What the thread works with.
struct Work {
    transform: IMFTransform,
    /// `None`: a decoder on the processor, see [`system_allowed`].
    device: Option<Device>,
    /// Keeps the device for the decoder.
    _manager: Option<IMFDXGIDeviceManager>,
    /// Memory of the card that can be read, of the size of the last picture.
    staging: Option<(ID3D11Texture2D, D3D11_TEXTURE2D_DESC)>,
    /// The visible size, and the size with what is added for the codec.
    size: (u32, u32),
    whole: (u32, u32),
    frames: i64,
}

fn pair(kind: &IMFMediaType, key: &GUID) -> Option<(u32, u32)> {
    // SAFETY: a question to a live object.
    let both = unsafe { kind.GetUINT64(key) }.ok()?;
    Some(((both >> 32) as u32, both as u32))
}

impl Work {
    fn open(codec: Codec, size: (u32, u32)) -> windows::core::Result<Self> {
        // SAFETY: usual calls of Media Foundation, all objects live until the end of the function or
        // go to the result.
        unsafe {
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            MFStartup(MF_VERSION, MFSTARTUP_LITE)?;
            let device = Device::open().ok().filter(|d| d.decodes(codec, size));
            if device.is_none() && !system_allowed() {
                return Err(MF_E_UNSUPPORTED_D3D_TYPE.into());
            }
            let activate = installed(codec)?.into_iter().next().ok_or(MF_E_NOT_FOUND)?;
            let transform: IMFTransform = activate.ActivateObject()?;
            if let Ok(about) = transform.GetAttributes() {
                // Each picture comes out at once.
                let _ = about.SetUINT32(&MF_LOW_LATENCY, 1);
            }
            let mut manager = None;
            if let Some(device) = &device {
                let mut token = 0;
                MFCreateDXGIDeviceManager(&mut token, &mut manager)?;
                let manager = manager.as_ref().ok_or(MF_E_NOT_FOUND)?;
                manager.ResetDevice(&device.device, token)?;
                transform.ProcessMessage(MFT_MESSAGE_SET_D3D_MANAGER, manager.as_raw() as usize)?;
            }
            let input = MFCreateMediaType()?;
            input.SetGUID(&MF_MT_MAJOR_TYPE, &MFMediaType_Video)?;
            input.SetGUID(&MF_MT_SUBTYPE, &codec.subtype())?;
            input.SetUINT64(
                &MF_MT_FRAME_SIZE,
                u64::from(size.0) << 32 | u64::from(size.1),
            )?;
            input.SetUINT32(&MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive.0 as u32)?;
            transform.SetInputType(0, &input, 0)?;
            let mut work = Self {
                transform,
                device,
                _manager: manager,
                staging: None,
                size,
                whole: size,
                frames: 0,
            };
            work.set_output()?;
            work.transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0)?;
            work.transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0)?;
            Ok(work)
        }
    }

    /// Asks for NV12. Returns the visible size if the decoder tells it.
    fn set_output(&mut self) -> windows::core::Result<Option<(u32, u32)>> {
        // SAFETY: usual calls of Media Foundation; the list of types ends with an error.
        unsafe {
            for i in 0.. {
                let kind = self.transform.GetOutputAvailableType(0, i)?;
                if kind.GetGUID(&MF_MT_SUBTYPE)? != MFVideoFormat_NV12 {
                    continue;
                }
                self.transform.SetOutputType(0, &kind, 0)?;
                self.whole = pair(&kind, &MF_MT_FRAME_SIZE).unwrap_or(self.size);
                let mut area = MFVideoArea::default();
                let bytes = std::slice::from_raw_parts_mut(
                    (&raw mut area).cast::<u8>(),
                    size_of::<MFVideoArea>(),
                );
                let told = kind.GetBlob(&MF_MT_MINIMUM_DISPLAY_APERTURE, bytes, None);
                let corner = area.OffsetX.value == 0 && area.OffsetY.value == 0;
                return Ok(
                    (told.is_ok() && corner && area.Area.cx > 0 && area.Area.cy > 0)
                        .then_some((area.Area.cx.unsigned_abs(), area.Area.cy.unsigned_abs())),
                );
            }
        }
        Err(MF_E_INVALIDMEDIATYPE.into())
    }

    fn decode(
        &mut self,
        frame: &[u8],
        size: Option<(u32, u32)>,
        to: &mut Picture,
    ) -> windows::core::Result<()> {
        self.size = size.unwrap_or(self.size);
        let len = frame.len() as u32;
        // SAFETY: the memory is locked for the time of copying and is as long as asked for.
        unsafe {
            let buffer = MFCreateMemoryBuffer(len)?;
            let mut start = std::ptr::null_mut();
            buffer.Lock(&mut start, None, None)?;
            std::ptr::copy_nonoverlapping(frame.as_ptr(), start, frame.len());
            buffer.Unlock()?;
            buffer.SetCurrentLength(len)?;
            let sample = MFCreateSample()?;
            sample.AddBuffer(&buffer)?;
            // The time has no meaning here, but it has to grow.
            const STEP: i64 = 10_000_000 / 60;
            sample.SetSampleTime(self.frames * STEP)?;
            sample.SetSampleDuration(STEP)?;
            self.frames += 1;
            self.transform.ProcessInput(0, &sample, 0)?;
        }
        loop {
            match self.output() {
                Ok(sample) => return self.read(&sample, to),
                Err(e) if e.code() == MF_E_TRANSFORM_STREAM_CHANGE => {
                    let told = self.set_output()?;
                    // Without a key frame the size is known only from the decoder.
                    if size.is_none() {
                        self.size = told.unwrap_or(self.whole);
                    }
                }
                // "More input is needed" too: a picture that comes later than its frame is of no
                // use, the usual decoder shows it at once.
                Err(e) => return Err(e),
            }
        }
    }

    fn output(&mut self) -> windows::core::Result<IMFSample> {
        // SAFETY: the references that the decoder puts into the structure are taken out of it.
        unsafe {
            let about = self.transform.GetOutputStreamInfo(0)?;
            let gives = (MFT_OUTPUT_STREAM_PROVIDES_SAMPLES.0
                | MFT_OUTPUT_STREAM_CAN_PROVIDE_SAMPLES.0) as u32;
            let mut own = None;
            if about.dwFlags & gives == 0 {
                let sample = MFCreateSample()?;
                sample.AddBuffer(&MFCreateMemoryBuffer(about.cbSize)?)?;
                own = Some(sample);
            }
            let mut buffers = [MFT_OUTPUT_DATA_BUFFER {
                pSample: std::mem::ManuallyDrop::new(own),
                ..Default::default()
            }];
            let mut status = 0;
            let done = self.transform.ProcessOutput(0, &mut buffers, &mut status);
            let [buffer] = buffers;
            let sample = std::mem::ManuallyDrop::into_inner(buffer.pSample);
            drop(std::mem::ManuallyDrop::into_inner(buffer.pEvents));
            done?;
            sample.ok_or(MF_E_NOT_FOUND.into())
        }
    }

    fn read(&mut self, sample: &IMFSample, to: &mut Picture) -> windows::core::Result<()> {
        // SAFETY: the memory is locked for the time of copying, and `copy` looks at its length.
        unsafe {
            let buffer = sample.GetBufferByIndex(0)?;
            let Ok(on_card) = buffer.cast::<IMFDXGIBuffer>() else {
                if self.device.is_some() {
                    // The decoder has quietly gone over to the processor.
                    return Err(MF_E_UNSUPPORTED_D3D_TYPE.into());
                }
                let mut start = std::ptr::null_mut();
                let mut len = 0;
                buffer.Lock(&mut start, None, Some(&mut len))?;
                let done = self.copy(
                    std::slice::from_raw_parts(start, len as usize),
                    self.whole.0 as usize,
                    self.whole.1 as usize,
                    to,
                );
                buffer.Unlock()?;
                return done;
            };
            let device = self.device.as_ref().ok_or(MF_E_NOT_FOUND)?;
            let mut texture: Option<ID3D11Texture2D> = None;
            on_card.GetResource(&ID3D11Texture2D::IID, (&raw mut texture).cast())?;
            let texture = texture.ok_or(MF_E_NOT_FOUND)?;
            let index = on_card.GetSubresourceIndex()?;
            let mut desc = D3D11_TEXTURE2D_DESC::default();
            texture.GetDesc(&mut desc);
            let same = self
                .staging
                .as_ref()
                .is_some_and(|(_, d)| (d.Width, d.Height) == (desc.Width, desc.Height));
            if !same {
                desc.ArraySize = 1;
                desc.MipLevels = 1;
                desc.Usage = D3D11_USAGE_STAGING;
                desc.BindFlags = 0;
                desc.CPUAccessFlags = D3D11_CPU_ACCESS_READ.0 as u32;
                desc.MiscFlags = 0;
                let mut staging = None;
                device
                    .device
                    .CreateTexture2D(&desc, None, Some(&mut staging))?;
                self.staging = Some((staging.ok_or(MF_E_NOT_FOUND)?, desc));
            }
            let (staging, desc) = self.staging.as_ref().ok_or(MF_E_NOT_FOUND)?;
            device
                .context
                .CopySubresourceRegion(staging, 0, 0, 0, 0, &texture, index, None);
            let mut map = D3D11_MAPPED_SUBRESOURCE::default();
            device
                .context
                .Map(staging, 0, D3D11_MAP_READ, 0, Some(&mut map))?;
            let (row, height) = (map.RowPitch as usize, desc.Height as usize);
            let done = self.copy(
                std::slice::from_raw_parts(map.pData.cast::<u8>(), row * height * 3 / 2),
                row,
                height,
                to,
            );
            device.context.Unmap(staging, 0);
            done
        }
    }

    /// Takes the visible part of NV12 with rows of `row` bytes; colours begin after `height` rows.
    fn copy(
        &self,
        from: &[u8],
        row: usize,
        height: usize,
        to: &mut Picture,
    ) -> windows::core::Result<()> {
        // Colours are one for four points.
        let (w, h) = (self.size.0 as usize, self.size.1 as usize);
        let (wide, rows) = (w.next_multiple_of(2), h.next_multiple_of(2));
        if w == 0 || h == 0 || wide > row || rows > height || from.len() < row * (height + rows / 2)
        {
            return Err(MF_E_INVALIDMEDIATYPE.into());
        }
        (to.width, to.height) = (w, h);
        to.bytes.clear();
        for y in (0..rows).chain(height..height + rows / 2) {
            to.bytes.extend_from_slice(&from[y * row..][..wide]);
        }
        Ok(())
    }
}

impl Drop for Work {
    fn drop(&mut self) {
        // SAFETY: the end of the work with the decoder.
        unsafe {
            let _ = self.transform.ProcessMessage(MFT_MESSAGE_COMMAND_FLUSH, 0);
            let _ = self
                .transform
                .ProcessMessage(MFT_MESSAGE_NOTIFY_END_STREAMING, 0);
        }
    }
}
