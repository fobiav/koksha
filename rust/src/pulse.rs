//! Sound cards of Linux through PulseAudio, and PipeWire in its name: 48 kHz, `f32`.

use std::ffi::{CStr, CString, c_char, c_int, c_void};
use std::ptr;

use crate::library::library;

const RATE: u32 = 48_000;

#[repr(C)]
pub(crate) struct Spec {
    format: c_int,
    rate: u32,
    channels: u8,
}

#[repr(C)]
pub(crate) struct Buffers {
    max: u32,
    target: u32,
    before: u32,
    request: u32,
    fragment: u32,
}

type New = unsafe extern "C" fn(
    *const c_char,
    *const c_char,
    c_int,
    *const c_char,
    *const c_char,
    *const Spec,
    *const c_void,
    *const Buffers,
    *mut c_int,
) -> *mut c_void;

library!(Simple, c"libpulse-simple.so.0", {
    new = c"pa_simple_new": New,
    read = c"pa_simple_read": unsafe extern "C" fn(*mut c_void, *mut c_void, usize, *mut c_int) -> c_int,
    write = c"pa_simple_write": unsafe extern "C" fn(*mut c_void, *const c_void, usize, *mut c_int) -> c_int,
    free = c"pa_simple_free": unsafe extern "C" fn(*mut c_void),
});

#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Direction {
    Out = 1,
    In = 2,
}

pub struct Stream {
    simple: Simple,
    stream: *mut c_void,
}

// SAFETY: the stream has no owner thread, and it is used by one at a time through `&mut`.
unsafe impl Send for Stream {}

impl Stream {
    /// `device` is the name the person sees, the usual one if there is no such. Sound goes in blocks
    /// of `block` frames; no more than `ahead` of them wait to be played.
    pub fn open(
        direction: Direction,
        device: Option<&str>,
        title: &CStr,
        channels: u8,
        block: usize,
        ahead: u32,
    ) -> Option<Self> {
        const FLOAT_LE: c_int = 5;
        let simple = Simple::load()?;
        let device = device.and_then(|name| find(direction, name));
        let spec = Spec {
            format: FLOAT_LE,
            rate: RATE,
            channels,
        };
        let block = (block * usize::from(channels) * size_of::<f32>()) as u32;
        let buffers = Buffers {
            max: u32::MAX,
            target: block * ahead,
            before: u32::MAX,
            request: block,
            fragment: block,
        };
        // SAFETY: all pointers live through the call, the empty ones are allowed.
        let stream = unsafe {
            (simple.new)(
                ptr::null(),
                c"Koksha".as_ptr(),
                direction as c_int,
                device.as_ref().map_or(ptr::null(), |d| d.as_ptr()),
                title.as_ptr(),
                &raw const spec,
                ptr::null(),
                &raw const buffers,
                ptr::null_mut(),
            )
        };
        (!stream.is_null()).then_some(Self { simple, stream })
    }

    /// Waits until there is room. `false`: the device is gone.
    pub fn write(&mut self, frames: &[f32]) -> bool {
        // SAFETY: the stream is open until it is dropped, the size is that of the slice.
        let result = unsafe {
            (self.simple.write)(
                self.stream,
                frames.as_ptr().cast(),
                size_of_val(frames),
                ptr::null_mut(),
            )
        };
        result == 0
    }

    /// Waits until the whole slice is filled. `false`: the device is gone.
    pub fn read(&mut self, frames: &mut [f32]) -> bool {
        // SAFETY: as above; any bytes make numbers.
        let result = unsafe {
            (self.simple.read)(
                self.stream,
                frames.as_mut_ptr().cast(),
                size_of_val(frames),
                ptr::null_mut(),
            )
        };
        result == 0
    }
}

impl Drop for Stream {
    fn drop(&mut self) {
        // SAFETY: opened by us and not used any more.
        unsafe { (self.simple.free)(self.stream) }
    }
}

// --- Devices by name ---

/// The beginning of `pa_source_info` and `pa_sink_info`.
#[repr(C)]
pub(crate) struct Info {
    name: *const c_char,
    index: u32,
    description: *const c_char,
}

type OnInfo = unsafe extern "C" fn(*mut c_void, *const Info, c_int, *mut c_void);
type List = unsafe extern "C" fn(*mut c_void, OnInfo, *mut c_void) -> *mut c_void;
type Drop1 = unsafe extern "C" fn(*mut c_void);

library!(Pulse, c"libpulse.so.0", {
    main_new = c"pa_mainloop_new": unsafe extern "C" fn() -> *mut c_void,
    main_api = c"pa_mainloop_get_api": unsafe extern "C" fn(*mut c_void) -> *mut c_void,
    main_step = c"pa_mainloop_iterate": unsafe extern "C" fn(*mut c_void, c_int, *mut c_int) -> c_int,
    main_free = c"pa_mainloop_free": Drop1,
    new = c"pa_context_new": unsafe extern "C" fn(*mut c_void, *const c_char) -> *mut c_void,
    connect = c"pa_context_connect": unsafe extern "C" fn(*mut c_void, *const c_char, c_int, *const c_void) -> c_int,
    state = c"pa_context_get_state": unsafe extern "C" fn(*mut c_void) -> c_int,
    disconnect = c"pa_context_disconnect": Drop1,
    unref = c"pa_context_unref": Drop1,
    sources = c"pa_context_get_source_info_list": List,
    sinks = c"pa_context_get_sink_info_list": List,
    done = c"pa_operation_unref": Drop1,
});

/// WebRTC tells devices of Linux by the name for people, and a stream is opened by the other one.
fn find(direction: Direction, device: &str) -> Option<CString> {
    devices(direction)?
        .into_iter()
        .find(|(_, title)| title == device)
        .map(|(name, _)| name)
}

/// What [`listed`] fills.
#[derive(Default)]
struct Found {
    devices: Vec<(CString, String)>,
    end: bool,
}

unsafe extern "C" fn listed(_: *mut c_void, info: *const Info, end: c_int, found: *mut c_void) {
    // SAFETY: `found` comes from `devices`, which waits for the end of the list; the strings live
    // during the call.
    unsafe {
        let found = &mut *found.cast::<Found>();
        if end != 0 || info.is_null() {
            found.end = true;
        } else if !(*info).name.is_null() && !(*info).description.is_null() {
            let title = CStr::from_ptr((*info).description).to_string_lossy();
            let name = CStr::from_ptr((*info).name).to_owned();
            found.devices.push((name, title.into_owned()));
        }
    }
}

/// Names and titles; `None` without a sound server.
fn devices(direction: Direction) -> Option<Vec<(CString, String)>> {
    const NO_AUTOSPAWN: c_int = 1;
    const READY: c_int = 4;
    let pulse = Pulse::load()?;
    let mut found = Found::default();
    // SAFETY: the calls go as the documentation of the library tells, in one thread; `found` lives
    // longer than the connection.
    unsafe {
        let main = (pulse.main_new)();
        if main.is_null() {
            return None;
        }
        let step = || (pulse.main_step)(main, 1, ptr::null_mut()) >= 0;
        let context = (pulse.new)((pulse.main_api)(main), c"Koksha".as_ptr());
        if !context.is_null() {
            let mut alive = (pulse.connect)(context, ptr::null(), NO_AUTOSPAWN, ptr::null()) >= 0;
            while alive && (pulse.state)(context) < READY {
                alive = step();
            }
            if alive && (pulse.state)(context) == READY {
                let list = match direction {
                    Direction::In => pulse.sources,
                    Direction::Out => pulse.sinks,
                };
                let asked = list(context, listed, (&raw mut found).cast());
                while !asked.is_null() && !found.end && (pulse.state)(context) == READY && step() {}
                if !asked.is_null() {
                    (pulse.done)(asked);
                }
            }
            (pulse.disconnect)(context);
            (pulse.unref)(context);
        }
        (pulse.main_free)(main);
    }
    found.end.then_some(found.devices)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// With a sound server: every device is opened by the name people see.
    #[test]
    #[ignore = "needs a sound server"]
    fn devices_are_found_by_title() {
        for direction in [Direction::In, Direction::Out] {
            let all = devices(direction).expect("a sound server");
            assert!(!all.is_empty());
            for (name, title) in all {
                assert_eq!(find(direction, &title), Some(name));
                let stream = Stream::open(direction, Some(&title), c"Test", 1, 480, 4);
                assert!(stream.is_some(), "{title}");
            }
            assert_eq!(find(direction, "no such"), None);
        }
    }
}
