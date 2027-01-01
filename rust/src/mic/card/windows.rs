//! WASAPI.

use std::collections::VecDeque;
use std::time::Duration;

use wasapi::{
    AudioCaptureClient, AudioClient, AudioRenderClient, Device, DeviceEnumerator, Direction,
    Handle, Role, SampleType, StreamMode, WasapiError, WaveFormat,
};

use crate::mic::sample::RATE;

/// Bytes in a stereo frame of playback.
const STEREO: usize = 8;

/// The chosen device or, if missing, the default communication device. It is opened by its name and
/// not as "the communication device": otherwise Windows takes the stream for a call and turns down
/// all other programs, sometimes even when the person has told it not to.
fn device(id: &str, direction: Direction) -> Result<Device, WasapiError> {
    let all = DeviceEnumerator::new()?;
    if !id.is_empty()
        && let Ok(d) = all.get_device(id)
    {
        return Ok(d);
    }
    let call = all.get_default_device_for_role(direction, Role::Communications)?;
    all.get_device(&call.get_id()?)
}

fn open(id: &str, direction: Direction) -> Result<AudioClient, WasapiError> {
    let mut client = device(id, direction)?.get_iaudioclient()?;
    // Playback is stereo: a single channel would sound only in the left ear.
    let channels = match direction {
        Direction::Capture => 1,
        Direction::Render => 2,
    };
    let format = WaveFormat::new(32, 32, SampleType::Float, RATE as usize, channels, None);
    let mode = match direction {
        Direction::Capture => StreamMode::EventsShared {
            autoconvert: true,
            buffer_duration_hns: 0,
        },
        Direction::Render => StreamMode::PollingShared {
            autoconvert: true,
            buffer_duration_hns: 1_000_000,
        },
    };
    client.initialize_client(&format, direction, mode, None)?;
    Ok(client)
}

pub struct Input {
    client: AudioClient,
    capture: AudioCaptureClient,
    event: Handle,
    bytes: VecDeque<u8>,
}

impl Input {
    pub fn open(id: &str) -> Option<Self> {
        Self::start(id).ok()
    }

    fn start(id: &str) -> Result<Self, WasapiError> {
        let _ = wasapi::initialize_mta();
        let client = open(id, Direction::Capture)?;
        let event = client.set_get_eventhandle()?;
        let capture = client.get_audiocaptureclient()?;
        client.start_stream()?;
        Ok(Self {
            client,
            capture,
            event,
            bytes: VecDeque::new(),
        })
    }

    /// Adds what has been heard; waits for it, but not for long. `None`: the microphone is gone.
    pub fn read(&mut self, samples: &mut Vec<f32>) -> Option<()> {
        if self.event.wait_for_event(100).is_err() {
            return Some(());
        }
        self.capture
            .read_from_device_to_deque(&mut self.bytes)
            .ok()?;
        while self.bytes.len() >= 4 {
            let b: Vec<u8> = self.bytes.drain(..4).collect();
            samples.push(f32::from_le_bytes([b[0], b[1], b[2], b[3]]));
        }
        Some(())
    }
}

impl Drop for Input {
    fn drop(&mut self) {
        let _ = self.client.stop_stream();
    }
}

pub struct Output {
    client: AudioClient,
    render: AudioRenderClient,
    queue: VecDeque<u8>,
}

impl Output {
    pub fn open(id: &str) -> Option<Self> {
        Self::start(id).ok()
    }

    fn start(id: &str) -> Result<Self, WasapiError> {
        let _ = wasapi::initialize_mta();
        let client = open(id, Direction::Render)?;
        let render = client.get_audiorenderclient()?;
        client.start_stream()?;
        Ok(Self {
            client,
            render,
            queue: VecDeque::new(),
        })
    }

    /// Never waits: what has not been played for too long is thrown away, otherwise the voice lags.
    /// `false`: the device is gone.
    pub fn offer(&mut self, samples: &[f32]) -> bool {
        /// Bytes, 100 ms.
        const MOST: usize = RATE as usize / 10 * STEREO;
        self.push(samples);
        let extra = self.queue.len().saturating_sub(MOST);
        self.queue.drain(..extra);
        self.write().is_ok()
    }

    /// Waits until no more than 50 ms are ahead: another choice is heard at once. `false`: the
    /// device is gone.
    pub fn play(&mut self, samples: &[f32]) -> bool {
        const AHEAD: u32 = RATE / 20;
        self.push(samples);
        loop {
            match self.client.get_current_padding() {
                Ok(ahead) if ahead > AHEAD => std::thread::sleep(Duration::from_millis(3)),
                Ok(_) => return self.write().is_ok(),
                Err(_) => return false,
            }
        }
    }

    fn push(&mut self, samples: &[f32]) {
        let bytes = samples.iter().flat_map(|s| [*s, *s]);
        self.queue.extend(bytes.flat_map(f32::to_le_bytes));
    }

    fn write(&mut self) -> Result<(), WasapiError> {
        let free = self.client.get_available_space_in_frames()? as usize;
        let frames = free.min(self.queue.len() / STEREO);
        self.render
            .write_to_device_from_deque(frames, &mut self.queue, None)
    }
}

impl Drop for Output {
    fn drop(&mut self) {
        let _ = self.client.stop_stream();
    }
}
