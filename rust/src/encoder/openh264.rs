//! The methods that stand in the table of OpenH264 instead of its own.

use std::collections::HashMap;
use std::ffi::c_void;
use std::mem::{offset_of, size_of};
use std::sync::{Arc, Mutex, MutexGuard, OnceLock};

use super::card::{Codec, Encoder, Format};
use super::table;
use super::windows::{H264, library, lock, planes, replace};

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

/// What compresses instead of an OpenH264 object.
struct Stand {
    encoder: Encoder,
    /// Of the last frame: WebRTC gets a pointer to it.
    size: i32,
}

type Stands = HashMap<usize, Arc<Mutex<Stand>>>;

/// By the address of the object.
fn stands() -> MutexGuard<'static, Stands> {
    static ALL: OnceLock<Mutex<Stands>> = OnceLock::new();
    lock(ALL.get_or_init(Mutex::default))
}

fn stand(this: *mut c_void) -> Option<Arc<Mutex<Stand>>> {
    stands().get(&(this as usize)).cloned()
}

/// Puts our methods into the table of OpenH264.
pub fn connect() -> Result<(), String> {
    let (base, image) = library()?;
    let at = table::find_table(image, base as usize).ok_or("the library is not known")?;
    // SAFETY: the table was recognised by the strings of its methods, and the signatures come from
    // `codec_api.h`. Each of our methods can stand in for its own one at any moment.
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
        for (slot, ours) in [
            (table::INITIALIZE_EXT, initialize as *const c_void),
            (table::UNINITIALIZE, uninitialize as *const c_void),
            (table::ENCODE_FRAME, encode as *const c_void),
            (table::FORCE_INTRA_FRAME, force_key as *const c_void),
            (table::SET_OPTION, set_option as *const c_void),
        ] {
            replace(table.add(slot), ours)?;
        }
    }
    Ok(())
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
    let (width, height) = (params.width.unsigned_abs(), params.height.unsigned_abs());
    let Some(name) = H264.name_for(width, height).filter(|_| done == 0) else {
        return done;
    };
    let format = Format {
        codec: Codec::H264,
        width,
        height,
        fps: (params.fps.round() as u32).clamp(1, 240),
        bits: params.bits.max(50_000).unsigned_abs(),
    };
    match Encoder::start(name, format) {
        Ok(encoder) => {
            let stand = Stand { encoder, size: 0 };
            stands().insert(this as usize, Arc::new(Mutex::new(stand)));
        }
        Err(e) => H264.give_up(&e),
    }
    done
}

unsafe extern "system" fn uninitialize(this: *mut c_void) -> i32 {
    stands().remove(&(this as usize));
    // SAFETY: the same object goes to its own method.
    unsafe { (original().uninitialize)(this) }
}

unsafe extern "system" fn force_key(this: *mut c_void, key: bool, layer: i32) -> i32 {
    if let Some(stand) = stand(this) {
        lock(&stand).encoder.key |= key;
    }
    // SAFETY: the same object goes to its own method.
    unsafe { (original().force_key)(this, key, layer) }
}

unsafe extern "system" fn set_option(this: *mut c_void, option: i32, value: *mut c_void) -> i32 {
    if option == BITRATE
        && !value.is_null()
        && let Some(stand) = stand(this)
    {
        // SAFETY: `SBitrateInfo`: a layer and its bits per second.
        let bits = unsafe { *value.cast::<i32>().add(1) };
        lock(&stand)
            .encoder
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
    if let Some(stand) = stand(this) {
        // SAFETY: WebRTC gives both for the time of the call.
        let done = unsafe {
            match (picture.as_ref(), info.as_mut()) {
                (Some(picture), Some(info)) => on_card(&mut lock(&stand), picture, info),
                _ => Err("got no picture".into()),
            }
        };
        match done {
            Ok(()) => return 0,
            Err(e) => {
                stands().remove(&(this as usize));
                H264.give_up(&e);
            }
        }
    }
    // The first frame that OpenH264 gets is a key one, so viewers go on from it.
    // SAFETY: the same object goes to its own method.
    unsafe { (original().encode)(this, picture, info) }
}

/// # Safety
/// `picture` points at three live planes (I420).
unsafe fn on_card(stand: &mut Stand, picture: &Picture, info: &mut Info) -> Result<(), String> {
    let [y, u, v, _] = picture.planes;
    let [rows, half, other, _] = picture.strides;
    let size = (picture.width.unsigned_abs(), picture.height.unsigned_abs());
    // SAFETY: see above.
    let planes = unsafe { planes([y, u, v], [rows, half, other], size) }?;
    stand.encoder.encode_planes(planes, size)?;
    let out = &stand.encoder.out;
    stand.size = out.bytes.len() as i32;
    info.count = 1;
    let layer = &mut info.layers[0];
    layer.pieces = 1;
    layer.lengths = &stand.size;
    layer.bytes = out.bytes.as_ptr();
    layer.kind = 1;
    layer.frame = if out.key { KEY_FRAME } else { USUAL_FRAME };
    info.kind = layer.frame;
    info.size = stand.size;
    info.time = picture.time;
    H264.works(stand.encoder.spent);
    Ok(())
}
