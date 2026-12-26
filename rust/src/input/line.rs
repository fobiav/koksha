//! The line of remote control: input goes from core to core over a direct connection of its own.
//!
//! Messages of a call go through the interface of both computers: while it draws, they wait, 15-30 ms
//! on a busy one. Here the interface of the controller only hands the input over, and that of the
//! sharer takes no part at all. The connection is encrypted between the two devices, and its
//! descriptions go inside the encrypted messages of the call (spec 07 §7.8), so nobody else can send
//! anything into it or repeat what was sent.
//!
//! Nothing waits for a lost packet: movements are not repeated, and presses go in every packet until
//! the other side says that it has done them.
//!
//! Each end lives in a thread of its own, above the usual priority. Without a line (no direct way, an
//! older version) the input goes as messages of the call.

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};
use tokio::sync::{Notify, mpsc, oneshot};
use tokio::time::{Instant, sleep_until, timeout};

use super::{Button, Work, lock};
use crate::error::CoreResult;
use crate::p2p::failed;
use crate::p2p::rtc::{Channel, Msg, Offer, Stage, answer};

/// Movements go no more often; of those that wait only the last one matters.
const MOVE_GAP: Duration = Duration::from_millis(4);
/// Presses that have not been confirmed are repeated after this.
const REPEAT: Duration = Duration::from_millis(15);
/// So many in a packet: it has to fit into one of the network.
const TOGETHER: usize = 12;
/// "I am here".
const BEAT: Duration = Duration::from_millis(250);
/// The other end is silent for so long: the line is broken.
const LOST: Duration = Duration::from_secs(1);
/// And then nothing may stay pressed. Longer than [`LOST`], so that the controller has already
/// gone over to the messages of the call.
const RELEASE: Duration = Duration::from_millis(1500);
/// What is measured is of the last 10 seconds.
const TRIPS: usize = 40;

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(tag = "t")]
enum Message {
    #[serde(rename = "m")]
    Move { i: i64, x: f64, y: f64 },
    #[serde(rename = "b")]
    Button {
        n: u8,
        d: bool,
        i: i64,
        x: Option<f64>,
        y: Option<f64>,
    },
    #[serde(rename = "w")]
    Wheel {
        n: i32,
        i: i64,
        x: Option<f64>,
        y: Option<f64>,
    },
    #[serde(rename = "k")]
    Key { c: u32, d: bool },
}

/// From the controller.
#[derive(Debug, Default, Serialize, Deserialize)]
struct Packet {
    n: u64,
    #[serde(skip_serializing_if = "Option::is_none")]
    movement: Option<Message>,
    /// Everything not confirmed yet, with numbers; the oldest first.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    presses: Vec<(u64, Message)>,
    /// An answer is needed.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    ask: bool,
}

/// From the sharer: the packet and the last press that has been done.
#[derive(Debug, Serialize, Deserialize)]
struct Answer {
    n: u64,
    done: u64,
}

fn read<T: DeserializeOwned>(msg: &Msg) -> Option<T> {
    match msg {
        Msg::Text(s) => serde_json::from_str(s).ok(),
        Msg::Binary(b) => serde_json::from_slice(b).ok(),
    }
}

fn write(packet: &impl Serialize) -> Msg {
    Msg::Binary(serde_json::to_vec(packet).unwrap_or_default())
}

/// Packets that need an answer: how long they go and how many are lost.
#[derive(Default)]
struct Trips(VecDeque<(u64, Instant, Option<Duration>)>);

impl Trips {
    fn sent(&mut self, n: u64) {
        if self.0.len() == TRIPS {
            self.0.pop_front();
        }
        self.0.push_back((n, Instant::now(), None));
    }

    fn back(&mut self, n: u64) {
        if let Some((_, at, took)) = self.0.iter_mut().find(|(i, ..)| *i == n) {
            *took = Some(at.elapsed());
        }
    }

    fn sum(&self) -> Option<Trip> {
        let mut took: Vec<_> = self.0.iter().filter_map(|(.., took)| *took).collect();
        took.sort();
        let usual = took.get(took.len() / 2)?;
        let late = self
            .0
            .iter()
            .filter(|(_, at, took)| took.is_none() && at.elapsed() > LOST);
        let lost = late.count();
        Some(Trip {
            ms: usual.as_secs_f64() * 500.0,
            lost: lost as f64 * 100.0 / (took.len() + lost) as f64,
        })
    }
}

/// How the input goes.
#[derive(Clone, Copy, Debug)]
pub struct Trip {
    /// One way, ms.
    pub ms: f64,
    /// Movements that do not arrive, %.
    pub lost: f64,
}

#[derive(Default)]
struct Shared {
    up: AtomicBool,
    /// The last movement that has not gone yet.
    movement: Mutex<Option<Message>>,
    moved: Notify,
    trips: Mutex<Trips>,
}

/// The end of the controller. Dropped, it closes the line.
pub struct Sender {
    pub sdp: String,
    shared: Arc<Shared>,
    presses: mpsc::UnboundedSender<Message>,
    answer: Option<oneshot::Sender<String>>,
}

impl Sender {
    pub async fn new(stun: Vec<String>) -> CoreResult<Self> {
        let (told, sdp) = oneshot::channel();
        let (answer, answered) = oneshot::channel::<String>();
        let (presses, waiting) = mpsc::unbounded_channel();
        let shared = Arc::new(Shared::default());
        let line = shared.clone();
        run("control-line", async move {
            let offer = match Offer::new(&stun, false).await {
                Ok(offer) => offer,
                Err(e) => return drop(told.send(Err(e))),
            };
            if told.send(Ok(offer.sdp.clone())).is_err() {
                return;
            }
            // The sender is dropped without an answer: not needed any more.
            let Ok(sdp) = answered.await else { return };
            if let Ok(channel) = offer.accept(&sdp) {
                send(channel, &line, waiting).await;
            }
            line.up.store(false, Ordering::Relaxed);
        })?;
        Ok(Self {
            sdp: sdp.await.map_err(failed)??,
            shared,
            presses,
            answer: Some(answer),
        })
    }

    pub fn accept(&mut self, sdp: String) {
        if let Some(answer) = self.answer.take() {
            let _ = answer.send(sdp);
        }
    }

    pub fn up(&self) -> bool {
        self.shared.up.load(Ordering::Relaxed)
    }

    /// `false`: there is no line, the message has to go another way. A `movement` may be replaced by
    /// a newer one or lost, anything else is repeated until it is done.
    pub fn send(&self, message: &str, movement: bool) -> bool {
        if !self.up() {
            return false;
        }
        let Ok(message) = serde_json::from_str(message) else {
            return false;
        };
        if movement {
            *lock(&self.shared.movement) = Some(message);
            self.shared.moved.notify_one();
            return true;
        }
        self.presses.send(message).is_ok()
    }

    pub fn trip(&self) -> Option<Trip> {
        if self.up() {
            lock(&self.shared.trips).sum()
        } else {
            None
        }
    }
}

async fn send(mut channel: Channel, line: &Shared, mut presses: mpsc::UnboundedReceiver<Message>) {
    if channel.opened().await != Stage::Open {
        return;
    }
    let mut waiting: VecDeque<(u64, Message)> = VecDeque::new();
    let (mut n, mut last) = (0, 0);
    let mut heard = Instant::now();
    // When the last packet went, and the last one with a question.
    let (mut sent, mut asked) = (heard - BEAT, heard - BEAT);
    loop {
        let moved = lock(&line.movement).is_some();
        let wake = if moved {
            sent + MOVE_GAP
        } else if waiting.is_empty() {
            asked + BEAT
        } else {
            sent + REPEAT
        };
        tokio::select! {
            biased;
            press = presses.recv() => match press {
                Some(press) => {
                    last += 1;
                    waiting.push_back((last, press));
                }
                None => return,
            },
            came = channel.recv() => match came {
                Some(msg) => {
                    heard = Instant::now();
                    if let Some(Answer { n, done }) = read(&msg) {
                        lock(&line.trips).back(n);
                        waiting.retain(|(i, _)| *i > done);
                        // Both ways are open.
                        line.up.store(true, Ordering::Relaxed);
                    }
                    continue;
                }
                None => return,
            },
            () = line.moved.notified(), if !moved => continue,
            () = sleep_until(wake) => {}
        }
        if heard.elapsed() > LOST {
            return;
        }
        n += 1;
        let packet = Packet {
            n,
            movement: lock(&line.movement).take(),
            presses: waiting.iter().take(TOGETHER).cloned().collect(),
            ask: !waiting.is_empty() || asked.elapsed() >= BEAT,
        };
        sent = Instant::now();
        if packet.ask {
            asked = sent;
            lock(&line.trips).sent(n);
        }
        if !channel.send(write(&packet)).await {
            return;
        }
    }
}

/// The end of the sharer: what comes is done at once by `act`. Dropped, it closes the line.
pub struct Receiver {
    pub sdp: String,
    _open: oneshot::Sender<()>,
}

impl Receiver {
    pub async fn new(
        offer: String,
        stun: Vec<String>,
        act: impl Fn(Work) + Send + Sync + 'static,
    ) -> CoreResult<Self> {
        let (told, sdp) = oneshot::channel();
        let (open, closed) = oneshot::channel::<()>();
        run("control-line", async move {
            let channel = match answer(&offer, &stun).await {
                Ok((sdp, channel)) => {
                    if told.send(Ok(sdp)).is_err() {
                        return;
                    }
                    channel
                }
                Err(e) => return drop(told.send(Err(e))),
            };
            tokio::select! {
                () = receive(channel, &act) => {}
                _ = closed => {}
            }
        })?;
        Ok(Self {
            sdp: sdp.await.map_err(failed)??,
            _open: open,
        })
    }
}

async fn receive(mut channel: Channel, act: &impl Fn(Work)) {
    if channel.opened().await != Stage::Open {
        return;
    }
    let mut doing = Doing::default();
    loop {
        let msg = match timeout(RELEASE, channel.recv()).await {
            Ok(Some(msg)) => msg,
            Ok(None) | Err(_) => {
                // Only what was pressed through this line is released when it breaks.
                if doing.used {
                    act(Work::Release);
                }
                return;
            }
        };
        if let Some(packet) = read(&msg)
            && let Some(answer) = doing.obey(packet, act)
        {
            // Closed: the next `recv` tells.
            channel.send(write(&answer)).await;
        }
    }
}

/// What has been done of what came.
struct Doing {
    /// The last movement and the last press.
    movement: i64,
    press: u64,
    used: bool,
}

impl Default for Doing {
    fn default() -> Self {
        Self {
            movement: -1,
            press: 0,
            used: false,
        }
    }
}

impl Doing {
    fn obey(&mut self, packet: Packet, act: &impl Fn(Work)) -> Option<Answer> {
        for (i, press) in packet.presses {
            // The same press comes many times.
            if i > self.press {
                self.press = i;
                self.used = true;
                obey(press, &mut self.movement, act);
            }
        }
        if let Some(movement) = packet.movement {
            self.used = true;
            obey(movement, &mut self.movement, act);
        }
        packet.ask.then_some(Answer {
            n: packet.n,
            done: self.press,
        })
    }
}

/// Numbers grow with every message of the mouse. A late movement is skipped, a press is always made
/// in its own place.
fn obey(message: Message, last: &mut i64, act: &impl Fn(Work)) {
    let mut follow = |i: i64, at: (Option<f64>, Option<f64>), press: bool| {
        let late = i <= *last;
        *last = i.max(*last);
        if let (Some(x), Some(y)) = at
            && (press || !late)
        {
            act(Work::Move(x / 10_000.0, y / 10_000.0));
        }
    };
    match message {
        Message::Move { i, x, y } => follow(i, (Some(x), Some(y)), false),
        Message::Button { n, d, i, x, y } => {
            if let Some(button) = Button::from_number(n) {
                follow(i, (x, y), true);
                act(Work::Button(button, d));
            }
        }
        Message::Wheel { n, i, x, y } => {
            follow(i, (x, y), false);
            act(Work::Wheel(n));
        }
        Message::Key { c, d } => {
            if let Some(scan) = super::scan_code(c) {
                act(Work::Key(scan, d));
            }
        }
    }
}

/// A thread with everything the line needs, above those that draw.
fn run(name: &str, work: impl Future<Output = ()> + Send + 'static) -> CoreResult<()> {
    std::thread::Builder::new()
        .name(name.into())
        .spawn(move || {
            #[cfg(windows)]
            super::windows::hurry();
            if let Ok(rt) = tokio::runtime::Builder::new_current_thread()
                .enable_all()
                .build()
            {
                rt.block_on(async {
                    work.await;
                    // The driver of the connection says goodbye.
                    tokio::time::sleep(Duration::from_millis(100)).await;
                });
            }
        })
        .map(drop)
        .map_err(failed)
}

#[cfg(test)]
mod tests {
    use super::*;

    async fn line() -> (Sender, Receiver, mpsc::UnboundedReceiver<Work>) {
        let (tx, rx) = mpsc::unbounded_channel();
        let mut a = Sender::new(vec![]).await.expect("offer");
        let b = Receiver::new(a.sdp.clone(), vec![], move |w| {
            let _ = tx.send(w);
        })
        .await
        .expect("answer");
        assert!(
            !a.send(r#"{"t":"k","c":4,"d":true}"#, false),
            "not open yet"
        );
        a.accept(b.sdp.clone());
        timeout(Duration::from_secs(10), async {
            while !a.up() {
                tokio::time::sleep(Duration::from_millis(5)).await;
            }
        })
        .await
        .expect("the line opens");
        (a, b, rx)
    }

    #[tokio::test]
    async fn input_goes_over_the_line() {
        let (a, _b, mut rx) = line().await;
        let took = Instant::now();
        assert!(a.send(r#"{"t":"m","i":1,"x":5000,"y":2500}"#, true));
        assert_eq!(rx.recv().await, Some(Work::Move(0.5, 0.25)));
        assert!(took.elapsed() < Duration::from_millis(100));
        a.send(r#"{"t":"b","n":0,"d":true,"i":2,"x":1000,"y":1000}"#, false);
        a.send(r#"{"t":"k","c":458756,"d":true}"#, false);
        assert_eq!(rx.recv().await, Some(Work::Move(0.1, 0.1)));
        assert_eq!(rx.recv().await, Some(Work::Button(Button::Left, true)));
        assert_eq!(rx.recv().await, Some(Work::Key(0x1E, true)));
        assert!(a.trip().is_some_and(|t| t.ms < 50.0 && t.lost == 0.0));

        // The controller is gone: nothing stays pressed.
        drop(a);
        assert_eq!(
            timeout(RELEASE * 3, rx.recv()).await.expect("in time"),
            Some(Work::Release)
        );
    }

    #[tokio::test]
    async fn the_controller_learns_that_the_line_is_gone() {
        let (a, b, _rx) = line().await;
        drop(b);
        timeout(LOST * 4, async {
            while a.up() {
                tokio::time::sleep(Duration::from_millis(20)).await;
            }
        })
        .await
        .expect("in time");
        assert!(!a.send(r#"{"t":"k","c":4,"d":true}"#, true));
    }

    /// Packets are lost, repeated and come in any order; every press is made once and in order.
    #[test]
    fn repeated_presses_are_made_once() {
        let done = Mutex::new(Vec::new());
        let act = |w| lock(&done).push(w);
        let key = |d| Message::Key { c: 0x0007_0004, d };
        let packet = |n, presses| Packet {
            n,
            presses,
            ask: true,
            ..Default::default()
        };
        let mut doing = Doing::default();
        // The first packet with only the first press is late.
        let two = || packet(2, vec![(1, key(true)), (2, key(false))]);
        assert_eq!(doing.obey(two(), &act).map(|a| a.done), Some(2));
        doing.obey(two(), &act);
        doing.obey(packet(1, vec![(1, key(true))]), &act);
        doing.obey(packet(3, vec![(2, key(false)), (3, key(true))]), &act);
        assert_eq!(
            *lock(&done),
            [
                Work::Key(0x1E, true),
                Work::Key(0x1E, false),
                Work::Key(0x1E, true)
            ]
        );
    }

    #[test]
    fn a_late_movement_is_skipped_a_press_is_not() {
        let done = Mutex::new(Vec::new());
        let act = |w| lock(&done).push(w);
        let mut last = -1;
        for m in [
            r#"{"t":"m","i":5,"x":5000,"y":5000}"#,
            r#"{"t":"m","i":4,"x":1000,"y":1000}"#,
            r#"{"t":"b","n":2,"d":true,"i":3,"x":2000,"y":2000}"#,
            r#"{"t":"b","n":9,"d":true,"i":7}"#,
            r#"{"t":"w","n":-3,"i":6}"#,
        ] {
            obey(serde_json::from_str(m).expect("json"), &mut last, &act);
        }
        assert_eq!(
            *lock(&done),
            [
                Work::Move(0.5, 0.5),
                Work::Move(0.2, 0.2),
                Work::Button(Button::Middle, true),
                Work::Wheel(-3)
            ]
        );
    }
}
