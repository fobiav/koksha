//! Sounds made on the spot and played at once: knocks under the keys, tunes of an old game console,
//! a fire. The player of the system starts a sound some hundred milliseconds late, which is too much
//! for typing, so these go to the sound card directly.
//!
//! What to play is told by pieces ([`Piece`]): tones and noise with their own time and fading.

mod mixer;
mod out;
mod piece;

use std::sync::{
    Mutex, MutexGuard,
    mpsc::{Receiver, RecvTimeoutError, Sender, channel},
};
use std::time::Duration;

pub use piece::{Kind, Piece, Wave};

use mixer::Mixer;

/// Samples per second.
pub const RATE: u32 = 48_000;

/// Frames that are made at a time: 5 ms.
const BLOCK: usize = 240;

/// The sound card is released after this long silence: it would keep the computer awake.
const IDLE: Duration = Duration::from_secs(3);

/// Pieces that start together.
#[derive(Clone, Debug, Default)]
pub struct Sound {
    pub pieces: Vec<Piece>,
    /// 0…1.
    pub volume: f32,
    /// Only what is lower than this, Hz.
    pub lowpass: Option<f32>,
    /// A blow so strong that it goes rough, and how much of it stays in the hall, 0…1.
    pub hall: Option<f32>,
}

enum Order {
    Play(Sound),
    /// How strong the fire burns, 0…1, and its volume.
    Fire(f32, f32),
}

static PLAYER: Mutex<Option<Sender<Order>>> = Mutex::new(None);

/// `Err`: nothing plays now, so there is nobody to tell.
fn tell(order: Order) -> Result<(), Order> {
    match player().as_ref() {
        Some(p) => p.send(order).map_err(|e| e.0),
        None => Err(order),
    }
}

fn player() -> MutexGuard<'static, Option<Sender<Order>>> {
    PLAYER.lock().unwrap_or_else(|e| e.into_inner())
}

/// The player goes away after a silence, the next sound starts it again.
fn start(order: Order) {
    let Err(order) = tell(order) else {
        return;
    };
    let (tx, rx) = channel();
    let _ = tx.send(order);
    let started = std::thread::Builder::new()
        .name("synth".into())
        .spawn(move || run(&rx));
    *player() = started.is_ok().then_some(tx);
}

pub fn play(sound: Sound) {
    if sound.volume > 0.0 && !sound.pieces.is_empty() {
        start(Order::Play(sound));
    }
}

/// The fire goes on by itself until it is told 0.
pub fn fire(level: f32, volume: f32) {
    let order = Order::Fire(level, volume);
    if level * volume > 0.0 {
        start(order);
    } else {
        // Nothing plays: nothing to put out.
        let _ = tell(order);
    }
}

fn run(orders: &Receiver<Order>) {
    // Without a sound card there is just no sound.
    let Some(mut out) = out::open() else {
        // The orders of a moment are dropped, a later one tries again.
        while orders.recv_timeout(IDLE).is_ok() {}
        return;
    };
    let mut mixer = Mixer::new(RATE);
    let mut block = vec![0.0f32; BLOCK * 2];
    let mut quiet = 0;
    loop {
        while let Ok(order) = orders.try_recv() {
            mixer.take(order);
        }
        if mixer.silent() {
            quiet += 1;
            if quiet * BLOCK >= IDLE.as_millis() as usize * RATE as usize / 1000 {
                match orders.recv_timeout(Duration::from_millis(1)) {
                    Ok(order) => mixer.take(order),
                    Err(RecvTimeoutError::Timeout) | Err(RecvTimeoutError::Disconnected) => return,
                }
                quiet = 0;
            }
        } else {
            quiet = 0;
        }
        mixer.fill(&mut block);
        // The device was unplugged or changed: the next sound opens the new one.
        if !out.write(&block) {
            return;
        }
    }
}
