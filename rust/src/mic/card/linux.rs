//! PulseAudio and PipeWire, see [`crate::pulse`].

use std::sync::mpsc::{SyncSender, TrySendError, sync_channel};

use crate::mic::sample::RATE;
use crate::pulse::{Direction, Stream};

/// 10 ms.
const BLOCK: usize = RATE as usize / 100;
/// Blocks that wait in the sound server.
const AHEAD: u32 = 4;
/// Blocks that wait for it.
const QUEUE: usize = 4;

fn open(direction: Direction, device: &str) -> Option<Stream> {
    let device = (!device.is_empty()).then_some(device);
    Stream::open(direction, device, c"Microphone test", 1, BLOCK, AHEAD)
}

pub struct Input(Stream);

impl Input {
    pub fn open(device: &str) -> Option<Self> {
        open(Direction::In, device).map(Self)
    }

    /// Adds what has been heard; waits for it, but not for long. `None`: the microphone is gone.
    pub fn read(&mut self, samples: &mut Vec<f32>) -> Option<()> {
        let old = samples.len();
        samples.resize(old + BLOCK, 0.0);
        self.0.read(&mut samples[old..]).then_some(())
    }
}

/// The sound server makes the writer wait, and the microphone must not, so a thread of its own
/// writes. It ends with the queue.
pub struct Output(SyncSender<Vec<f32>>);

impl Output {
    pub fn open(device: &str) -> Option<Self> {
        let mut stream = open(Direction::Out, device)?;
        let (queue, blocks) = sync_channel::<Vec<f32>>(QUEUE);
        std::thread::spawn(move || {
            while let Ok(block) = blocks.recv() {
                if !stream.write(&block) {
                    break;
                }
            }
        });
        Some(Self(queue))
    }

    /// Never waits: what there is no room for is thrown away, otherwise the voice lags. `false`: the
    /// device is gone.
    pub fn offer(&mut self, samples: &[f32]) -> bool {
        !matches!(
            self.0.try_send(samples.to_vec()),
            Err(TrySendError::Disconnected(_))
        )
    }

    /// Waits until no more than a few blocks are ahead: another choice is heard at once. `false`:
    /// the device is gone.
    pub fn play(&mut self, samples: &[f32]) -> bool {
        self.0.send(samples.to_vec()).is_ok()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// With a sound server whose usual microphone hears the usual speakers.
    #[test]
    #[ignore = "needs a sound server with a loop"]
    fn a_tone_comes_back() {
        let mut output = Output::open("").expect("speakers");
        let mut input = Input::open("").expect("a microphone");
        let tone: Vec<f32> = (0..BLOCK * 100)
            .map(|i| 0.5 * (i as f32 * 440.0 * std::f32::consts::TAU / RATE as f32).sin())
            .collect();
        std::thread::spawn(move || {
            for block in tone.chunks(BLOCK) {
                assert!(output.play(block));
            }
        });
        let mut heard = Vec::new();
        while heard.len() < RATE as usize {
            input.read(&mut heard).expect("the microphone is there");
        }
        let peak = heard.iter().fold(0.0f32, |m, s| m.max(s.abs()));
        assert!((0.45..0.55).contains(&peak), "{peak}");
    }
}
