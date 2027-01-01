//! The functions that stand in the table of libaom (AV1) instead of its own.

use std::collections::HashMap;
use std::ffi::c_void;
use std::mem::offset_of;
use std::sync::{Arc, Mutex, MutexGuard, OnceLock};

use super::card::{Codec, Encoder, Format};
use super::table;
use super::windows::{AV1, library, lock, planes, replace};

/// `aom_codec_ctx_t`. `own` is what all the other functions get: the data of this encoder.
#[repr(C)]
struct Context {
    name: *const u8,
    functions: *const c_void,
    error: i32,
    details: *const u8,
    flags: i32,
    config: *const Config,
    own: *mut c_void,
}

/// `aom_codec_enc_cfg_t`, its beginning.
#[repr(C)]
struct Config {
    usage: u32,
    threads: u32,
    profile: u32,
    width: u32,
    height: u32,
    others: [u32; 29],
    /// `rc_target_bitrate`.
    kbps: u32,
}

/// `aom_image_t`, its beginning.
#[repr(C)]
struct Image {
    format: u32,
    colours: [u32; 6],
    whole_width: u32,
    whole_height: u32,
    depth: u32,
    width: u32,
    height: u32,
    render_width: u32,
    render_height: u32,
    x_shift: u32,
    y_shift: u32,
    planes: [*const u8; 3],
    rows: [i32; 3],
}

/// `aom_codec_cx_pkt_t` with a frame.
#[repr(C)]
struct Packet {
    kind: i32,
    bytes: *const u8,
    size: usize,
    time: i64,
    duration: u32,
    flags: u32,
    partition: i32,
    shown_size: usize,
    /// The library itself knows other kinds, which are longer.
    rest: [u64; 12],
}

// The places that this library itself uses (looked up in its code).
const _: () = assert!(offset_of!(Context, config) == 0x28 && offset_of!(Context, own) == 0x30);
const _: () = assert!(offset_of!(Config, width) == 0xc && offset_of!(Config, kbps) == 0x88);
const _: () = assert!(offset_of!(Image, width) == 0x28 && offset_of!(Image, rows) == 0x58);
const _: () = assert!(offset_of!(Packet, size) == 0x10 && offset_of!(Packet, flags) == 0x24);

/// `AOM_IMG_FMT_I420`.
const I420: u32 = 0x102;
/// `AOM_CODEC_CX_FRAME_PKT`.
const FRAME: i32 = 0;
/// `AOM_EFLAG_FORCE_KF` of a picture and `AOM_FRAME_IS_KEY` of a frame.
const KEY: u32 = 1;
/// WebRTC counts the time of AV1 in these parts of a second.
const TICKS: u32 = 90_000;
/// Of 255. Neither fine nor coarse, so WebRTC draws no conclusions from it.
const UNKNOWN_QUANTIZER: u32 = 150;

type Init = unsafe extern "system" fn(*mut Context) -> i32;
type Destroy = unsafe extern "system" fn(*mut c_void) -> i32;
type Encode = unsafe extern "system" fn(*mut c_void, *const Image, i64, u32, u32) -> i32;
type GetFrame = unsafe extern "system" fn(*mut c_void, *mut *const c_void) -> *const Packet;
type SetConfig = unsafe extern "system" fn(*mut c_void, *const Config) -> i32;
/// Gets a list of arguments: here one, where to put the number.
type Quantizer = unsafe extern "system" fn(*mut c_void, *const *mut i32) -> i32;

/// The functions of libaom itself.
struct Original {
    init: Init,
    destroy: Destroy,
    encode: Encode,
    get_frame: GetFrame,
    set_config: SetConfig,
    quantizer: Quantizer,
}

static ORIGINAL: OnceLock<Original> = OnceLock::new();

/// Stands in the table only after the original functions are kept.
fn original() -> &'static Original {
    ORIGINAL.get().expect("kept before the table is changed")
}

/// What compresses instead of an encoder of libaom.
struct Stand {
    size: (u32, u32),
    bits: u32,
    /// Begins with the first picture: only then the number of pictures per second is known.
    encoder: Option<Encoder>,
    /// The last frame. WebRTC reads it before it gives another picture.
    packet: Packet,
    /// It has not been taken yet.
    waiting: bool,
}

// SAFETY: the pointers of the packet lead to the last frame of the encoder beside it.
unsafe impl Send for Stand {}

type Stands = HashMap<usize, Arc<Mutex<Stand>>>;

/// By the address of the data of libaom.
fn stands() -> MutexGuard<'static, Stands> {
    static ALL: OnceLock<Mutex<Stands>> = OnceLock::new();
    lock(ALL.get_or_init(Mutex::default))
}

fn stand(own: *mut c_void) -> Option<Arc<Mutex<Stand>>> {
    stands().get(&(own as usize)).cloned()
}

impl Stand {
    fn new(config: &Config) -> Self {
        Self {
            size: (config.width, config.height),
            bits: bits(config),
            encoder: None,
            packet: Packet {
                kind: FRAME,
                bytes: std::ptr::null(),
                size: 0,
                time: 0,
                duration: 0,
                flags: 0,
                partition: -1,
                shown_size: 0,
                rest: [0; 12],
            },
            waiting: false,
        }
    }

    /// # Safety
    /// `image` is a live picture.
    unsafe fn encode(
        &mut self,
        image: &Image,
        time: i64,
        duration: u32,
        flags: u32,
    ) -> Result<(), String> {
        if image.format != I420 {
            return Err("got a picture of another kind".into());
        }
        let size = (image.width, image.height);
        // SAFETY: see above.
        let planes = unsafe { planes(image.planes, image.rows, size) }?;
        let encoder = match &mut self.encoder {
            Some(encoder) => encoder,
            none => {
                let name = AV1.name().ok_or("is not used any more")?;
                none.insert(Encoder::start(
                    name,
                    Format {
                        codec: Codec::Av1,
                        width: self.size.0,
                        height: self.size.1,
                        fps: (TICKS / duration.max(1)).clamp(1, 240),
                        bits: self.bits,
                    },
                )?)
            }
        };
        encoder.key |= flags & KEY != 0;
        encoder.encode_planes(planes, size)?;
        let out = &encoder.out;
        self.packet.bytes = out.bytes.as_ptr();
        self.packet.size = out.bytes.len();
        self.packet.shown_size = out.bytes.len();
        self.packet.time = time;
        self.packet.duration = duration;
        self.packet.flags = if out.key { KEY } else { 0 };
        self.waiting = true;
        AV1.works(encoder.spent);
        Ok(())
    }
}

fn bits(config: &Config) -> u32 {
    config.kbps.saturating_mul(1000).max(50_000)
}

/// Libaom is made ready as well: it takes over if the card fails.
unsafe extern "system" fn init(context: *mut Context) -> i32 {
    // SAFETY: the context lives until the end of the call; libaom puts its data there.
    unsafe {
        let done = (original().init)(context);
        if done == 0
            && let Some(context) = context.as_ref()
            && let Some(config) = context.config.as_ref()
            && !context.own.is_null()
            && AV1.name_for(config.width, config.height).is_some()
        {
            let stand = Arc::new(Mutex::new(Stand::new(config)));
            stands().insert(context.own as usize, stand);
        }
        done
    }
}

unsafe extern "system" fn destroy(own: *mut c_void) -> i32 {
    stands().remove(&(own as usize));
    // SAFETY: the same object goes to its own function.
    unsafe { (original().destroy)(own) }
}

unsafe extern "system" fn set_config(own: *mut c_void, config: *const Config) -> i32 {
    // SAFETY: the same arguments go to their own function.
    let done = unsafe { (original().set_config)(own, config) };
    // SAFETY: the settings live until the end of the call.
    if let Some(config) = unsafe { config.as_ref() }
        && done == 0
        && let Some(stand) = stand(own)
    {
        if AV1.name_for(config.width, config.height).is_none() {
            stands().remove(&(own as usize));
            return done;
        }
        let mut stand = lock(&stand);
        stand.bits = bits(config);
        if stand.size != (config.width, config.height) {
            stand.size = (config.width, config.height);
            stand.encoder = None;
        }
        let bits = stand.bits;
        if let Some(encoder) = &mut stand.encoder {
            encoder.rate.set_target(bits);
        }
    }
    done
}

unsafe extern "system" fn encode(
    own: *mut c_void,
    image: *const Image,
    time: i64,
    duration: u32,
    flags: u32,
) -> i32 {
    // SAFETY: WebRTC gives a live picture for the time of the call; without one it asks for the rest
    // of the frames, and the card keeps none.
    if let Some(image) = unsafe { image.as_ref() }
        && let Some(stand) = stand(own)
    {
        // SAFETY: the same.
        let done = unsafe { lock(&stand).encode(image, time, duration, flags) };
        match done {
            Ok(()) => return 0,
            Err(e) => {
                stands().remove(&(own as usize));
                AV1.give_up(&e);
            }
        }
    }
    // The first frame that libaom gets is a key one, so viewers go on from it.
    // SAFETY: the same arguments go to their own function.
    unsafe { (original().encode)(own, image, time, duration, flags) }
}

unsafe extern "system" fn get_frame(own: *mut c_void, at: *mut *const c_void) -> *const Packet {
    if let Some(stand) = stand(own) {
        let mut stand = lock(&stand);
        return if std::mem::take(&mut stand.waiting) {
            &raw const stand.packet
        } else {
            std::ptr::null()
        };
    }
    // SAFETY: the same arguments go to their own function.
    unsafe { (original().get_frame)(own, at) }
}

unsafe extern "system" fn quantizer(own: *mut c_void, arguments: *const *mut i32) -> i32 {
    if let Some(stand) = stand(own)
        && let Some(encoder) = &lock(&stand).encoder
    {
        let told = encoder.out.quantizer.unwrap_or(UNKNOWN_QUANTIZER).min(255);
        // SAFETY: the argument is a place for a number.
        if let Some(to) = unsafe { arguments.as_ref().and_then(|to| to.as_mut()) } {
            *to = told as i32;
            return 0;
        }
    }
    // SAFETY: the same arguments go to their own function.
    unsafe { (original().quantizer)(own, arguments) }
}

/// Puts our functions into the table of libaom.
pub fn connect() -> Result<(), String> {
    let (base, image) = library()?;
    let at = table::find_aom(image, base as usize).ok_or("the library is not known")?;
    // SAFETY: the table was recognised by what lies in it, and the signatures come from the sources
    // of the same version. Each of our functions can stand in for its own one at any moment: it
    // knows nothing of the encoders that began earlier and hands them over.
    unsafe {
        let slot = |place: usize| base.add(place).cast::<*const c_void>();
        let place = |function: usize| slot(at.functions + function);
        let original = Original {
            init: std::mem::transmute::<*const c_void, Init>(place(table::AOM_INIT).read()),
            destroy: std::mem::transmute::<*const c_void, Destroy>(
                place(table::AOM_DESTROY).read(),
            ),
            encode: std::mem::transmute::<*const c_void, Encode>(place(table::AOM_ENCODE).read()),
            get_frame: std::mem::transmute::<*const c_void, GetFrame>(
                place(table::AOM_GET_FRAME).read(),
            ),
            set_config: std::mem::transmute::<*const c_void, SetConfig>(
                place(table::AOM_SET_CONFIG).read(),
            ),
            quantizer: std::mem::transmute::<*const c_void, Quantizer>(slot(at.quantizer).read()),
        };
        // Our functions look for the original ones, so those are kept first.
        ORIGINAL.set(original).map_err(|_| "connected already")?;
        for (slot, ours) in [
            (place(table::AOM_DESTROY), destroy as *const c_void),
            (place(table::AOM_ENCODE), encode as *const c_void),
            (place(table::AOM_GET_FRAME), get_frame as *const c_void),
            (place(table::AOM_SET_CONFIG), set_config as *const c_void),
            (slot(at.quantizer), quantizer as *const c_void),
            // The last one: from now on encoders get a stand-in.
            (place(table::AOM_INIT), init as *const c_void),
        ] {
            replace(slot, ours)?;
        }
    }
    Ok(())
}
