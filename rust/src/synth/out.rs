//! The sound card: 48 kHz, stereo, as little delay as the system gives.

/// Somewhere to put sound.
pub trait Out {
    /// Interleaved stereo; waits until there is room. `false`: the device is gone.
    fn write(&mut self, frames: &[f32]) -> bool;
}

#[cfg(windows)]
pub fn open() -> Option<Box<dyn Out>> {
    windows::Card::open()
        .ok()
        .map(|c| Box::new(c) as Box<dyn Out>)
}

#[cfg(target_os = "android")]
pub fn open() -> Option<Box<dyn Out>> {
    android::Card::open().map(|c| Box::new(c) as Box<dyn Out>)
}

#[cfg(target_os = "linux")]
pub fn open() -> Option<Box<dyn Out>> {
    linux::Card::open().map(|c| Box::new(c) as Box<dyn Out>)
}

#[cfg(not(any(windows, target_os = "android", target_os = "linux")))]
pub fn open() -> Option<Box<dyn Out>> {
    None
}

#[cfg(windows)]
mod windows {
    use std::collections::VecDeque;

    use wasapi::{
        AudioClient, AudioRenderClient, DeviceEnumerator, Direction, Handle, SampleType,
        StreamMode, WasapiError, WaveFormat,
    };

    pub struct Card {
        client: AudioClient,
        render: AudioRenderClient,
        event: Handle,
        queue: VecDeque<u8>,
    }

    const FRAME: usize = 8;

    impl Card {
        pub fn open() -> Result<Self, WasapiError> {
            let _ = wasapi::initialize_mta();
            // The usual device, not the one for calls: that would turn down other programs.
            let device = DeviceEnumerator::new()?.get_default_device(Direction::Render)?;
            let mut client = device.get_iaudioclient()?;
            let format = WaveFormat::new(
                32,
                32,
                SampleType::Float,
                super::super::RATE as usize,
                2,
                None,
            );
            let mode = StreamMode::EventsShared {
                autoconvert: true,
                buffer_duration_hns: 0,
            };
            client.initialize_client(&format, Direction::Render, mode, None)?;
            let event = client.set_get_eventhandle()?;
            let render = client.get_audiorenderclient()?;
            client.start_stream()?;
            Ok(Self {
                client,
                render,
                event,
                queue: VecDeque::new(),
            })
        }

        fn put(&mut self) -> Result<(), WasapiError> {
            while !self.queue.is_empty() {
                let free = self.client.get_available_space_in_frames()? as usize;
                let frames = free.min(self.queue.len() / FRAME);
                if frames == 0 {
                    self.event.wait_for_event(500)?;
                    continue;
                }
                self.render
                    .write_to_device_from_deque(frames, &mut self.queue, None)?;
            }
            Ok(())
        }
    }

    impl super::Out for Card {
        fn write(&mut self, frames: &[f32]) -> bool {
            self.queue
                .extend(frames.iter().flat_map(|s| s.to_le_bytes()));
            self.put().is_ok()
        }
    }

    impl Drop for Card {
        fn drop(&mut self) {
            let _ = self.client.stop_stream();
        }
    }
}

/// A function of a system library that may be missing: then there is no sound, but the app starts.
#[cfg(any(target_os = "android", target_os = "linux"))]
macro_rules! library {
    ($name:ident, $file:literal, { $($field:ident = $symbol:literal: $kind:ty,)* }) => {
        struct $name { $($field: $kind,)* }

        impl $name {
            fn load() -> Option<Self> {
                use std::ffi::c_void;
                // SAFETY: the names are C strings; the library stays loaded for good.
                let lib = unsafe { libc::dlopen($file.as_ptr(), libc::RTLD_NOW) };
                if lib.is_null() {
                    return None;
                }
                Some(Self { $($field: {
                    // SAFETY: as above.
                    let f = unsafe { libc::dlsym(lib, $symbol.as_ptr()) };
                    if f.is_null() {
                        return None;
                    }
                    // SAFETY: the type is the one from the header of the library.
                    unsafe { std::mem::transmute::<*mut c_void, $kind>(f) }
                },)* })
            }
        }
    };
}

#[cfg(target_os = "linux")]
mod linux {
    use std::ffi::{c_char, c_int, c_void};

    use super::super::{BLOCK, RATE};

    #[repr(C)]
    struct Spec {
        format: c_int,
        rate: u32,
        channels: u8,
    }

    #[repr(C)]
    struct Buffers {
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

    // PulseAudio, and PipeWire in its name.
    library!(Pulse, c"libpulse-simple.so.0", {
        new = c"pa_simple_new": New,
        write = c"pa_simple_write": unsafe extern "C" fn(*mut c_void, *const c_void, usize, *mut c_int) -> c_int,
        free = c"pa_simple_free": unsafe extern "C" fn(*mut c_void),
    });

    pub struct Card {
        pulse: Pulse,
        stream: *mut c_void,
    }

    impl Card {
        pub fn open() -> Option<Self> {
            const PLAYBACK: c_int = 1;
            const FLOAT_LE: c_int = 5;
            let pulse = Pulse::load()?;
            let spec = Spec {
                format: FLOAT_LE,
                rate: RATE,
                channels: 2,
            };
            let block = (BLOCK * 2 * size_of::<f32>()) as u32;
            let buffers = Buffers {
                max: u32::MAX,
                target: block * 4,
                before: u32::MAX,
                request: block,
                fragment: u32::MAX,
            };
            // SAFETY: all pointers live through the call, the empty ones are allowed.
            let stream = unsafe {
                (pulse.new)(
                    std::ptr::null(),
                    c"Koksha".as_ptr(),
                    PLAYBACK,
                    std::ptr::null(),
                    c"Effects".as_ptr(),
                    &raw const spec,
                    std::ptr::null(),
                    &raw const buffers,
                    std::ptr::null_mut(),
                )
            };
            (!stream.is_null()).then_some(Self { pulse, stream })
        }
    }

    impl super::Out for Card {
        fn write(&mut self, frames: &[f32]) -> bool {
            // SAFETY: the stream is open until it is dropped, the size is that of the slice.
            let result = unsafe {
                (self.pulse.write)(
                    self.stream,
                    frames.as_ptr().cast(),
                    size_of_val(frames),
                    std::ptr::null_mut(),
                )
            };
            result == 0
        }
    }

    impl Drop for Card {
        fn drop(&mut self) {
            // SAFETY: opened by us and not used any more.
            unsafe { (self.pulse.free)(self.stream) }
        }
    }
}

#[cfg(target_os = "android")]
mod android {
    use std::ffi::c_void;

    use super::super::{BLOCK, RATE};

    type Set = unsafe extern "C" fn(*mut c_void, i32);
    type Do = unsafe extern "C" fn(*mut c_void) -> i32;

    // AAudio, since Android 8.
    library!(Audio, c"libaaudio.so", {
        builder = c"AAudio_createStreamBuilder": unsafe extern "C" fn(*mut *mut c_void) -> i32,
        format = c"AAudioStreamBuilder_setFormat": Set,
        channels = c"AAudioStreamBuilder_setChannelCount": Set,
        rate = c"AAudioStreamBuilder_setSampleRate": Set,
        mode = c"AAudioStreamBuilder_setPerformanceMode": Set,
        open = c"AAudioStreamBuilder_openStream": unsafe extern "C" fn(*mut c_void, *mut *mut c_void) -> i32,
        delete = c"AAudioStreamBuilder_delete": Do,
        buffer = c"AAudioStream_setBufferSizeInFrames": unsafe extern "C" fn(*mut c_void, i32) -> i32,
        start = c"AAudioStream_requestStart": Do,
        write = c"AAudioStream_write": unsafe extern "C" fn(*mut c_void, *const c_void, i32, i64) -> i32,
        close = c"AAudioStream_close": Do,
    });

    // Since Android 9: the volume of the system sounds and not of the music.
    library!(Usage, c"libaaudio.so", {
        usage = c"AAudioStreamBuilder_setUsage": Set,
    });

    pub struct Card {
        audio: Audio,
        stream: *mut c_void,
    }

    impl Card {
        pub fn open() -> Option<Self> {
            const FLOAT: i32 = 2;
            const LOW_LATENCY: i32 = 12;
            const SONIFICATION: i32 = 13;
            let audio = Audio::load()?;
            let mut builder = std::ptr::null_mut();
            let mut stream = std::ptr::null_mut();
            // SAFETY: the builder is given by the library and freed once, the stream is closed in
            // `drop`.
            unsafe {
                if (audio.builder)(&raw mut builder) != 0 {
                    return None;
                }
                (audio.format)(builder, FLOAT);
                (audio.channels)(builder, 2);
                (audio.rate)(builder, RATE as i32);
                (audio.mode)(builder, LOW_LATENCY);
                if let Some(u) = Usage::load() {
                    (u.usage)(builder, SONIFICATION);
                }
                let opened = (audio.open)(builder, &raw mut stream);
                (audio.delete)(builder);
                if opened != 0 {
                    return None;
                }
                let card = Self { audio, stream };
                (card.audio.buffer)(stream, BLOCK as i32 * 4);
                ((card.audio.start)(stream) == 0).then_some(card)
            }
        }
    }

    impl super::Out for Card {
        fn write(&mut self, frames: &[f32]) -> bool {
            const TIMEOUT: i64 = 500_000_000;
            let mut rest = frames;
            while !rest.is_empty() {
                // SAFETY: the stream is open, the count is that of the slice.
                let done = unsafe {
                    (self.audio.write)(
                        self.stream,
                        rest.as_ptr().cast(),
                        rest.len() as i32 / 2,
                        TIMEOUT,
                    )
                };
                if done <= 0 {
                    return false;
                }
                rest = &rest[done as usize * 2..];
            }
            true
        }
    }

    impl Drop for Card {
        fn drop(&mut self) {
            // SAFETY: opened by us and not used any more.
            unsafe { (self.audio.close)(self.stream) };
        }
    }
}
