//! A WebRTC connection with one data channel. `str0m` does not touch the network: the background
//! task here carries packets between it and the UDP sockets.

use std::future::poll_fn;
use std::net::SocketAddr;
use std::task::Poll;
use std::time::Duration;

use str0m::change::{SdpAnswer, SdpOffer, SdpPendingOffer};
use str0m::channel::{ChannelConfig, ChannelId, Reliability};
use str0m::net::{Protocol, Receive};
use str0m::{Candidate, Event, IceConnectionState, Input, Output, Rtc};
use tokio::io::ReadBuf;
use tokio::sync::{mpsc, watch};
use tokio::time::{Instant, sleep_until};

use super::failed;
use super::gather::{Local, gather};
use crate::error::CoreResult;

const LABEL: &str = "koksha-p2p";
/// How long to wait for the connection.
const OPEN_TIMEOUT: Duration = Duration::from_secs(30);
/// Data in flight: the speed on long routes depends on it.
const SEND_BUFFER: usize = 4 * 1024 * 1024;
/// Incoming messages in the queue: 4 pieces of 64 frames with a margin.
const INBOX: usize = 512;
const OUTBOX: usize = 64;

/// A channel message.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Msg {
    Text(String),
    Binary(Vec<u8>),
}

/// How far a connection has got: tells what was in the way when it did not open.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Stage {
    /// No packet has got through.
    Silent,
    /// Packets go both ways, the channel is not open yet.
    Reached,
    Open,
}

/// An open connection. A dropped `Channel` sends the rest of its queue and closes.
pub struct Channel {
    tx: mpsc::Sender<Msg>,
    rx: mpsc::Receiver<Msg>,
    stage: watch::Receiver<Stage>,
}

impl Channel {
    /// Waits until the channel opens; another stage means that it will not.
    pub async fn opened(&mut self) -> Stage {
        self.stage.wait_for(|s| *s == Stage::Open).await.ok();
        *self.stage.borrow()
    }

    /// `false`: the connection is gone. Waits until there is room in the queue.
    pub async fn send(&self, msg: Msg) -> bool {
        self.tx.send(msg).await.is_ok()
    }

    /// `None`: the connection was closed or not established.
    pub async fn recv(&mut self) -> Option<Msg> {
        self.rx.recv().await
    }
}

/// A connection offer: `sdp` goes to the other side, the answer to [`Offer::accept`].
pub struct Offer {
    pub sdp: String,
    rtc: Rtc,
    pending: SdpPendingOffer,
    channel: ChannelId,
    locals: Vec<Local>,
}

impl Offer {
    /// `sure`: messages arrive all and in order. Otherwise each goes once and waits for no other.
    pub async fn new(stun: &[String], sure: bool) -> CoreResult<Self> {
        let (mut rtc, locals) = prepare(stun).await?;
        let mut change = rtc.sdp_api();
        let channel = change.add_channel_with_config(ChannelConfig {
            label: LABEL.to_owned(),
            ordered: sure,
            reliability: if sure {
                Reliability::Reliable
            } else {
                Reliability::MaxRetransmits { retransmits: 0 }
            },
            ..Default::default()
        });
        let (offer, pending) = change.apply().ok_or_else(|| failed("nothing to offer"))?;
        Ok(Self {
            sdp: offer.to_sdp_string(),
            rtc,
            pending,
            channel,
            locals,
        })
    }

    pub fn accept(mut self, answer: &str) -> CoreResult<Channel> {
        let answer = SdpAnswer::from_sdp_string(answer).map_err(failed)?;
        self.rtc
            .sdp_api()
            .accept_answer(self.pending, answer)
            .map_err(failed)?;
        Ok(spawn(self.rtc, self.locals, Some(self.channel)))
    }
}

/// Answers an offer: SDP for the other side and the connection.
pub async fn answer(offer: &str, stun: &[String]) -> CoreResult<(String, Channel)> {
    let offer = SdpOffer::from_sdp_string(offer).map_err(failed)?;
    let (mut rtc, locals) = prepare(stun).await?;
    let answer = rtc.sdp_api().accept_offer(offer).map_err(failed)?;
    Ok((answer.to_sdp_string(), spawn(rtc, locals, None)))
}

/// What addresses an SDP offers, for the journal: how many of the own network and external ones,
/// without the addresses themselves.
pub fn addresses(sdp: &str) -> String {
    let count = |kind: &str| sdp.lines().filter(|l| l.contains(kind)).count();
    format!(
        "{} local and {} external",
        count(" typ host"),
        count(" typ srflx")
    )
}

async fn prepare(stun: &[String]) -> CoreResult<(Rtc, Vec<Local>)> {
    let locals = gather(stun).await;
    if locals.is_empty() {
        return Err(failed("no network"));
    }
    let mut rtc = Rtc::builder()
        .clear_codecs()
        .set_sctp_max_buffered_amount(SEND_BUFFER)
        .build(std::time::Instant::now());
    for l in &locals {
        if let Ok(c) = Candidate::host(l.addr, "udp") {
            rtc.add_local_candidate(c);
        }
        if let Some(m) = l.mapped
            && let Ok(c) = Candidate::server_reflexive(m, l.addr, "udp")
        {
            rtc.add_local_candidate(c);
        }
    }
    Ok((rtc, locals))
}

fn spawn(rtc: Rtc, locals: Vec<Local>, channel: Option<ChannelId>) -> Channel {
    let (tx, outbox) = mpsc::channel(OUTBOX);
    let (inbox, rx) = mpsc::channel(INBOX);
    let (reached, stage) = watch::channel(Stage::Silent);
    let driver = Driver {
        rtc,
        locals,
        channel,
        reached,
        open: false,
        outbox,
        inbox,
        waiting: None,
        closing: false,
    };
    // Any engine error means one thing: the connection is gone.
    tokio::spawn(async move { driver.run().await.ok() });
    Channel { tx, rx, stage }
}

struct Driver {
    rtc: Rtc,
    locals: Vec<Local>,
    channel: Option<ChannelId>,
    reached: watch::Sender<Stage>,
    open: bool,
    outbox: mpsc::Receiver<Msg>,
    inbox: mpsc::Sender<Msg>,
    /// A message that did not fit into the send buffer.
    waiting: Option<Msg>,
    /// The `Channel` was dropped: send the rest and close.
    closing: bool,
}

enum Step {
    Out(Option<Msg>),
    Packet(usize, SocketAddr, usize),
    Timeout,
    Abandoned,
}

impl Driver {
    async fn run(mut self) -> CoreResult<()> {
        let give_up = Instant::now() + OPEN_TIMEOUT;
        let mut buf = vec![0u8; 2048];
        // The engine sends nothing until it is told the time. Without this the answering side kept
        // silent waiting for a packet, and the router let none in: it had sent none itself.
        self.rtc
            .handle_input(Input::Timeout(std::time::Instant::now()))
            .map_err(failed)?;
        loop {
            let Some(wake) = self.drain().await? else {
                return Ok(());
            };
            if self.open {
                if self.flush()? {
                    continue;
                }
                if self.closing && self.waiting.is_none() && self.buffered() == 0 {
                    return Ok(());
                }
            } else if Instant::now() >= give_up {
                return Ok(());
            }
            let wake = Instant::from_std(wake).min(if self.open {
                Instant::now() + OPEN_TIMEOUT
            } else {
                give_up
            });
            let step = tokio::select! {
                m = self.outbox.recv(), if self.open && self.waiting.is_none() && !self.closing => Step::Out(m),
                () = self.inbox.closed(), if !self.open => Step::Abandoned,
                (i, from, n) = recv_any(&self.locals, &mut buf) => Step::Packet(i, from, n),
                () = sleep_until(wake) => Step::Timeout,
            };
            let now = std::time::Instant::now();
            match step {
                Step::Out(None) => self.closing = true,
                Step::Out(m) => self.waiting = m,
                Step::Abandoned => return Ok(()),
                Step::Packet(i, from, n) => {
                    // Unrelated garbage on the port is no reason to break the connection.
                    if let Ok(r) = Receive::new(Protocol::Udp, from, self.locals[i].addr, &buf[..n])
                    {
                        self.rtc
                            .handle_input(Input::Receive(now, r))
                            .map_err(failed)?;
                    }
                }
                Step::Timeout => self.rtc.handle_input(Input::Timeout(now)).map_err(failed)?,
            }
        }
    }

    /// Sends everything the engine has collected. `None`: the connection has ended.
    async fn drain(&mut self) -> CoreResult<Option<std::time::Instant>> {
        loop {
            match self.rtc.poll_output().map_err(failed)? {
                Output::Timeout(t) => return Ok(self.rtc.is_alive().then_some(t)),
                Output::Transmit(t) => {
                    if let Some(l) = self.locals.iter().find(|l| l.addr == t.source) {
                        // The engine repeats a lost packet itself.
                        let _ = l.socket.send_to(&t.contents, t.destination).await;
                    }
                }
                Output::Event(Event::IceConnectionStateChange(
                    IceConnectionState::Disconnected,
                )) => return Ok(None),
                Output::Event(Event::IceConnectionStateChange(
                    IceConnectionState::Connected | IceConnectionState::Completed,
                )) => {
                    self.reached.send_if_modified(|s| {
                        let first = *s == Stage::Silent;
                        *s = (*s).max(Stage::Reached);
                        first
                    });
                }
                Output::Event(Event::ChannelOpen(id, _)) => {
                    self.reached.send_replace(Stage::Open);
                    self.channel = Some(id);
                    self.open = true;
                }
                Output::Event(Event::ChannelClose(_)) => return Ok(None),
                Output::Event(Event::ChannelData(d)) => {
                    let msg = if d.binary {
                        Msg::Binary(d.data)
                    } else {
                        Msg::Text(String::from_utf8(d.data).map_err(failed)?)
                    };
                    // The queue is full: the other side sends more than was asked for.
                    if !self.closing && self.inbox.try_send(msg).is_err() {
                        return Ok(None);
                    }
                }
                Output::Event(_) => {}
            }
        }
    }

    /// Writes a postponed message; `true` if written and the engine must be polled.
    fn flush(&mut self) -> CoreResult<bool> {
        let (Some(msg), Some(id)) = (self.waiting.take(), self.channel) else {
            return Ok(false);
        };
        let Some(mut ch) = self.rtc.channel(id) else {
            return Err(failed("the channel is closed"));
        };
        let sent = match &msg {
            Msg::Text(s) => ch.write(false, s.as_bytes()),
            Msg::Binary(b) => ch.write(true, b),
        }
        .map_err(failed)?;
        if !sent {
            self.waiting = Some(msg);
        }
        Ok(sent)
    }

    fn buffered(&mut self) -> usize {
        self.channel
            .and_then(|id| self.rtc.channel(id))
            .map_or(0, |mut c| c.buffered_amount())
    }
}

/// The first packet from any socket: `(socket, from, length)`.
async fn recv_any(locals: &[Local], buf: &mut [u8]) -> (usize, SocketAddr, usize) {
    poll_fn(|cx| {
        for (i, l) in locals.iter().enumerate() {
            // Windows reports ICMP "port unreachable" for an earlier send as a receive error: such
            // errors are skipped.
            for _ in 0..16 {
                let mut b = ReadBuf::new(buf);
                match l.socket.poll_recv_from(cx, &mut b) {
                    Poll::Ready(Ok(from)) => return Poll::Ready((i, from, b.filled().len())),
                    Poll::Ready(Err(_)) => {}
                    Poll::Pending => break,
                }
            }
        }
        Poll::Pending
    })
    .await
}

#[cfg(test)]
mod tests {
    use tokio::time::timeout;

    use super::*;

    /// A router lets packets in only after one has gone out, so the answering side must not wait for
    /// the other one: here nobody ever writes to it.
    #[tokio::test]
    async fn answering_side_speaks_first() {
        let offer = Offer::new(&[], true).await.expect("offer");
        let (_, _channel) = answer(&offer.sdp, &[]).await.expect("answer");
        let mut buf = [0; 2048];
        let packet = timeout(Duration::from_secs(3), recv_any(&offer.locals, &mut buf)).await;
        assert!(packet.is_ok(), "the answering side is silent");
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn data_channel_between_two_peers() {
        let offer = Offer::new(&[], true).await.expect("offer");
        let (sdp, mut b) = answer(&offer.sdp, &[]).await.expect("answer");
        assert_eq!(addresses(&sdp).split(" and ").nth(1), Some("0 external"));
        let mut a = offer.accept(&sdp).expect("accept");
        assert_eq!(b.opened().await, Stage::Open);
        assert!(b.send(Msg::Text("give".into())).await);
        assert_eq!(a.recv().await, Some(Msg::Text("give".into())));

        // Larger than the send buffer: checks waiting and order.
        let total = 500u32;
        let reader = tokio::spawn(async move {
            for i in 0..total {
                let Some(Msg::Binary(m)) = b.recv().await else {
                    panic!("the connection closed at {i}");
                };
                assert_eq!(m.len(), 16 * 1024);
                assert_eq!(m[..4], i.to_be_bytes());
            }
            b
        });
        for i in 0..total {
            let mut m = vec![0; 16 * 1024];
            m[..4].copy_from_slice(&i.to_be_bytes());
            assert!(a.send(Msg::Binary(m)).await);
        }
        let b = reader.await.expect("reader");
        drop(b);
    }
}
