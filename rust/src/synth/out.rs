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

#[cfg(target_os = "linux")]
mod linux {
    use super::super::BLOCK;
    use crate::pulse::{Direction, Stream};

    pub struct Card(Stream);

    impl Card {
        pub fn open() -> Option<Self> {
            Stream::open(Direction::Out, None, c"Effects", 2, BLOCK, 4).map(Self)
        }
    }

    impl super::Out for Card {
        fn write(&mut self, frames: &[f32]) -> bool {
            self.0.write(frames)
        }
    }
}

#[cfg(target_os = "android")]
mod android {
    use std::ffi::c_void;

    use super::super::{BLOCK, RATE};
    use crate::library::library;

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
