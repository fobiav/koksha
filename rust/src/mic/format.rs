//! Sound cards with an unusual format. WebRTC opens a device only at 48, 44.1, 16, 96, 32 or 8 kHz
//! with one, two or four channels, otherwise there is no sound at all; professional cards may work
//! at 192 kHz or give eight channels at once. Windows can convert any format itself if it is asked
//! to, and WebRTC does not ask. Only when such a device is present, the two methods of
//! `IAudioClient` that WebRTC calls are replaced: what the device refuses is asked for again with
//! conversion.

use std::ffi::c_void;
use std::sync::OnceLock;

use windows::Win32::Media::Audio::{
    AUDCLNT_E_UNSUPPORTED_FORMAT, AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM,
    AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY, DEVICE_STATE_ACTIVE, EDataFlow, IAudioClient,
    IMMDevice, IMMDeviceEnumerator, MMDeviceEnumerator, WAVEFORMATEX, WAVEFORMATEXTENSIBLE,
    WAVEFORMATEXTENSIBLE_0, eCapture, eRender,
};
use windows::Win32::System::Com::{
    CLSCTX_ALL, COINIT_MULTITHREADED, CoCreateInstance, CoInitializeEx, CoTaskMemFree,
};
use windows::Win32::System::Memory::{PAGE_PROTECTION_FLAGS, PAGE_READWRITE, VirtualProtect};
use windows::core::{GUID, HRESULT, Interface, Result};

/// What WebRTC tries, in its order.
const RATES: [u32; 6] = [48_000, 44_100, 16_000, 96_000, 32_000, 8_000];
const CHANNELS: [u16; 3] = [2, 1, 4];

const EXTENSIBLE: u16 = 0xfffe;
const PCM: GUID = GUID::from_u128(0x00000001_0000_0010_8000_00aa00389b71);
const S_OK: HRESULT = HRESULT(0);

type IsFormatSupported = unsafe extern "system" fn(
    *mut c_void,
    i32,
    *const WAVEFORMATEX,
    *mut *mut WAVEFORMATEX,
) -> HRESULT;
type Initialize = unsafe extern "system" fn(
    *mut c_void,
    i32,
    u32,
    i64,
    i64,
    *const WAVEFORMATEX,
    *const GUID,
) -> HRESULT;

/// The methods of the system.
static SYSTEM: OnceLock<(IsFormatSupported, Initialize)> = OnceLock::new();

/// Call before the microphone or the sound of a call is turned on.
pub fn prepare() {
    // COM of the caller stays as it is.
    let _ = std::thread::spawn(|| {
        // SAFETY: ordinary Core Audio calls; the objects live inside this thread.
        unsafe {
            let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
            let _ = look();
        }
    })
    .join();
}

unsafe fn look() -> Result<()> {
    if SYSTEM.get().is_some() {
        return Ok(());
    }
    unsafe {
        let all: IMMDeviceEnumerator = CoCreateInstance(&MMDeviceEnumerator, None, CLSCTX_ALL)?;
        for client in clients(&all, eCapture)?
            .into_iter()
            .chain(clients(&all, eRender)?)
        {
            if !RATES
                .iter()
                .any(|rate| CHANNELS.iter().any(|n| takes(&client, *rate, *n)))
            {
                replace(&client);
                break;
            }
        }
    }
    Ok(())
}

unsafe fn clients(all: &IMMDeviceEnumerator, flow: EDataFlow) -> Result<Vec<IAudioClient>> {
    unsafe {
        let list = all.EnumAudioEndpoints(flow, DEVICE_STATE_ACTIVE)?;
        Ok((0..list.GetCount()?)
            .filter_map(|i| {
                let device: IMMDevice = list.Item(i).ok()?;
                device.Activate(CLSCTX_ALL, None).ok()
            })
            .collect())
    }
}

/// Whether the device takes 16-bit sound of this kind without conversion.
unsafe fn takes(client: &IAudioClient, rate: u32, channels: u16) -> bool {
    let align = channels * 2;
    let format = WAVEFORMATEXTENSIBLE {
        Format: WAVEFORMATEX {
            wFormatTag: EXTENSIBLE,
            nChannels: channels,
            nSamplesPerSec: rate,
            nAvgBytesPerSec: rate * u32::from(align),
            nBlockAlign: align,
            wBitsPerSample: 16,
            cbSize: 22,
        },
        Samples: WAVEFORMATEXTENSIBLE_0 {
            wValidBitsPerSample: 16,
        },
        dwChannelMask: 0,
        SubFormat: PCM,
    };
    let mut closest = std::ptr::null_mut();
    unsafe {
        let answer = client.IsFormatSupported(
            AUDCLNT_SHAREMODE_SHARED,
            (&raw const format).cast(),
            Some(&mut closest),
        );
        CoTaskMemFree(Some(closest.cast()));
        answer == S_OK
    }
}

/// Puts our methods into the table shared by all sound clients of the program.
unsafe fn replace(client: &IAudioClient) {
    unsafe {
        let table = client.vtable();
        if SYSTEM
            .set((
                std::mem::transmute::<*const c_void, IsFormatSupported>(
                    table.IsFormatSupported as *const c_void,
                ),
                std::mem::transmute::<*const c_void, Initialize>(table.Initialize as *const c_void),
            ))
            .is_err()
        {
            return;
        }
        write(
            &raw const table.IsFormatSupported as *mut *const c_void,
            is_format_supported as *const c_void,
        );
        write(
            &raw const table.Initialize as *mut *const c_void,
            initialize as *const c_void,
        );
    }
}

unsafe fn write(place: *mut *const c_void, method: *const c_void) {
    unsafe {
        let mut access = PAGE_PROTECTION_FLAGS::default();
        let size = size_of::<*const c_void>();
        if VirtualProtect(place.cast(), size, PAGE_READWRITE, &mut access).is_ok() {
            place.write_volatile(method);
            let _ = VirtualProtect(place.cast(), size, access, &mut access);
        }
    }
}

unsafe extern "system" fn is_format_supported(
    this: *mut c_void,
    mode: i32,
    format: *const WAVEFORMATEX,
    closest: *mut *mut WAVEFORMATEX,
) -> HRESULT {
    let Some((system, _)) = SYSTEM.get() else {
        return AUDCLNT_E_UNSUPPORTED_FORMAT;
    };
    unsafe {
        let answer = system(this, mode, format, closest);
        // Windows converts to anything reasonable, the first thing WebRTC asks for will do.
        if answer == S_OK
            || mode != AUDCLNT_SHAREMODE_SHARED.0
            || format.is_null()
            || (*format).nSamplesPerSec != RATES[0]
            || (*format).wBitsPerSample != 16
        {
            return answer;
        }
        if !closest.is_null() {
            CoTaskMemFree(Some((*closest).cast()));
            *closest = std::ptr::null_mut();
        }
        S_OK
    }
}

unsafe extern "system" fn initialize(
    this: *mut c_void,
    mode: i32,
    flags: u32,
    buffer: i64,
    period: i64,
    format: *const WAVEFORMATEX,
    session: *const GUID,
) -> HRESULT {
    let Some((_, system)) = SYSTEM.get() else {
        return AUDCLNT_E_UNSUPPORTED_FORMAT;
    };
    unsafe {
        let answer = system(this, mode, flags, buffer, period, format, session);
        if answer != AUDCLNT_E_UNSUPPORTED_FORMAT || mode != AUDCLNT_SHAREMODE_SHARED.0 {
            return answer;
        }
        let flags =
            flags | AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM | AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY;
        system(this, mode, flags, buffer, period, format, session)
    }
}
