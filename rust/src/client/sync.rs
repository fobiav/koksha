//! Event stream: the WebSocket `/api/v0/ws` with reconnecting, and parsing what the server sends
//! (spec 03 §3.7).

use std::sync::Arc;
use std::time::Duration;

use futures_util::{SinkExt, StreamExt};
use koksha_proto::event::{ClientMessage, Event, ServerControl, StreamItem};
use koksha_proto::room::RoomsResponse;
use tokio::sync::mpsc;
use tokio_tungstenite::tungstenite::Message;
use tokio_tungstenite::tungstenite::protocol::frame::coding::CloseCode;
use tokio_tungstenite::{Connector, client_async_tls_with_config};

use super::{Client, ClientUpdate, LinkState, UpdateKind};
use crate::e2ee::ToDevice;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::journal;
use crate::net::{dial, tls_config};
use crate::store::visible;

const POS: &str = "stream.pos";
const RESTORED: &str = "backup.restored";
const PING_EVERY: Duration = Duration::from_secs(30);
/// How long to wait for any answer to a ping: a phone that changed its network does not learn that
/// the old connection is dead.
const PONG_WAIT: Duration = Duration::from_secs(10);
const CONNECT_WAIT: Duration = Duration::from_secs(20);
const BACKOFF_MAX: Duration = Duration::from_secs(30);
/// An event that takes longer keeps the next ones waiting: worth a line in the journal.
const SLOW_EVENT: Duration = Duration::from_secs(3);
/// Close code "invalid token".
const CLOSE_AUTH: u16 = 4000;

enum Ended {
    /// The connection broke: reconnect.
    Lost,
    /// The session is no longer valid.
    LoggedOut,
    Stopped,
}

impl Client {
    pub(super) async fn run(self) {
        let mut stop = self.inner.stop.subscribe();
        let mut backoff = Duration::from_secs(1);
        let mut prepared = false;
        loop {
            if *stop.borrow() {
                return;
            }
            self.set_link(LinkState::Connecting);
            if !prepared {
                prepared = match self.prepare().await {
                    Ok(()) => true,
                    Err(e) if unauthorized(&e) => {
                        self.emit(ClientUpdate::of(UpdateKind::LoggedOut));
                        return;
                    }
                    Err(e) => {
                        journal::add("Connection", format!("the start is not finished: {e}"));
                        false
                    }
                };
            }
            // It is too early to connect without keys on the server: messages for this device would
            // be encrypted without it, and it would never read them.
            let (ended, was_ready) = if prepared {
                match self.connect_once(&mut stop).await {
                    Ok(r) => r,
                    Err(e) if unauthorized(&e) => (Ended::LoggedOut, false),
                    Err(e) => {
                        journal::add("Connection", format!("broken: {e}"));
                        (Ended::Lost, false)
                    }
                }
            } else {
                (Ended::Lost, false)
            };
            *self.inner.ws_tx.lock().unwrap_or_else(|e| e.into_inner()) = None;
            if was_ready {
                backoff = Duration::from_secs(1);
            }
            match ended {
                Ended::Stopped => return,
                Ended::LoggedOut => {
                    self.emit(ClientUpdate::of(UpdateKind::LoggedOut));
                    return;
                }
                Ended::Lost => {
                    if !was_ready {
                        self.note_home_down();
                    }
                    self.set_link(LinkState::Offline);
                    journal::add(
                        "Connection",
                        format!("the next attempt in {} s", backoff.as_secs()),
                    );
                    tokio::select! {
                        _ = tokio::time::sleep(backoff) => {}
                        _ = self.inner.nudge.notified() => {
                            journal::add("Connection", "asked to connect now");
                            backoff = Duration::from_secs(1);
                        }
                        _ = stop.changed() => return,
                    }
                    backoff = (backoff * 2).min(BACKOFF_MAX);
                }
            }
        }
    }

    fn set_link(&self, state: LinkState) {
        *self.inner.link.lock().unwrap_or_else(|e| e.into_inner()) = state;
        self.emit(ClientUpdate::connection(state));
    }

    /// State of the connection now.
    pub fn link(&self) -> LinkState {
        *self.inner.link.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Find out now whether the connection is alive, and connect if there is none: the phone woke up
    /// or changed its network.
    pub fn check_connection(&self) {
        self.inner.nudge.notify_one();
    }

    /// Steps before the first connection: keys, the backup of keys, the room list.
    async fn prepare(&self) -> CoreResult<()> {
        self.start_catching_up();
        let c = &self.inner.crypto;
        c.publish_keys().await?;
        if self.inner.store.kv_get(RESTORED)?.is_none() {
            let sessions = c.restore_backup().await?;
            self.inner.store.kv_set(RESTORED, b"1")?;
            self.retry_decrypt(&sessions)?;
        }
        // Chat settings do not stop the startup: if they did not arrive, the previous ones stay.
        self.refresh_prefs().await.ok();
        self.refresh_rooms().await
    }

    /// Reads the room list again and loads what was missed.
    pub async fn refresh_rooms(&self) -> CoreResult<()> {
        let r: RoomsResponse = self.inner.api.get(&["rooms"], &[]).await?;
        self.inner.store.replace_rooms(&r.rooms)?;
        let peers: Vec<String> = r.rooms.iter().filter_map(|x| x.peer.clone()).collect();
        self.fetch_missing_profiles(peers);
        for room in &r.rooms {
            let local_max = self
                .inner
                .store
                .seq_range(&room.room_id)?
                .map(|(_, max)| max);
            let caught_up = match (&room.last_event, local_max) {
                (Some(last), Some(max)) if last.seq > max => {
                    self.fill_gap(&room.room_id, max).await
                }
                // The last event was an edit or reaction: nothing to show in the list.
                (Some(last), None) if !visible(&last.kind, room.kind.is_shared()) => {
                    self.fetch_latest(&room.room_id).await
                }
                _ => Ok(()),
            };
            match caught_up {
                Ok(()) => {}
                // There is no connection: the other rooms would fail too.
                Err(e) if e.kind == CoreErrorKind::Network => return Err(e),
                // One broken room does not keep the person from all the others.
                Err(e) => journal::add("Connection", format!("a room is not read: {e}")),
            }
        }
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        Ok(())
    }

    async fn connect_once(
        &self,
        stop: &mut tokio::sync::watch::Receiver<bool>,
    ) -> CoreResult<(Ended, bool)> {
        let url = self.inner.api.ws_url()?;
        let net = |e: tokio_tungstenite::tungstenite::Error| {
            CoreError::new(CoreErrorKind::Network, e.to_string())
        };
        let connector = Connector::Rustls(Arc::new(tls_config()));
        let connect = async {
            let tcp = dial(&url).await?;
            client_async_tls_with_config(url.as_str(), tcp, None, Some(connector))
                .await
                .map_err(net)
        };
        let started = tokio::time::Instant::now();
        let (ws, _) = tokio::time::timeout(CONNECT_WAIT, connect)
            .await
            .map_err(|_| CoreError::new(CoreErrorKind::Network, "no answer"))??;
        let (mut sink, mut stream) = ws.split();
        self.start_catching_up();
        let since = self.inner.store.kv_i64(POS)?.unwrap_or(0);
        let auth = ClientMessage::Auth {
            token: self.inner.api.token().to_owned(),
            since,
            away: self.away(),
            phone: cfg!(target_os = "android"),
        };
        sink.send(Message::text(json(&auth))).await.map_err(net)?;

        let (tx, mut rx) = mpsc::unbounded_channel::<ClientMessage>();
        let mut ready = false;
        let mut ping = tokio::time::interval(PING_EVERY);
        ping.tick().await;
        // When a ping went out that nothing has answered yet.
        let mut asked: Option<tokio::time::Instant> = None;
        loop {
            let silent = asked.map(|at| at + PONG_WAIT);
            tokio::select! {
                _ = stop.changed() => {
                    let _ = sink.close().await;
                    return Ok((Ended::Stopped, ready));
                }
                () = async { tokio::time::sleep_until(silent.unwrap_or_else(tokio::time::Instant::now)).await }, if silent.is_some() => {
                    journal::add("Connection", "the server does not answer a ping");
                    return Ok((Ended::Lost, ready));
                }
                () = async {
                    tokio::select! {
                        _ = ping.tick() => {}
                        () = self.inner.nudge.notified() => {}
                    }
                } => {
                    asked.get_or_insert_with(tokio::time::Instant::now);
                    sink.send(Message::text(json(&ClientMessage::Ping))).await.map_err(net)?;
                }
                Some(out) = rx.recv() => {
                    sink.send(Message::text(json(&out))).await.map_err(net)?;
                }
                msg = stream.next() => {
                    let Some(msg) = msg else {
                        journal::add("Connection", "the stream has ended");
                        return Ok((Ended::Lost, ready));
                    };
                    asked = None;
                    match msg.map_err(net)? {
                        Message::Text(t) => {
                            if let Ok(ctl) = serde_json::from_str::<ServerControl>(&t) {
                                if let ServerControl::Ready { pos } = ctl {
                                    ready = true;
                                    journal::add(
                                        "Connection",
                                        format!("ready in {} ms", started.elapsed().as_millis()),
                                    );
                                    self.inner.store.kv_set_i64(POS, pos)?;
                                    *self.inner.ws_tx.lock().unwrap_or_else(|e| e.into_inner()) = Some(tx.clone());
                                    self.note_home_up();
                                    self.caught_up().ok();
                                    self.set_link(LinkState::Online);
                                    self.flush_pending();
                                    if self.idle() || self.away() {
                                        let _ = tx.send(self.device());
                                    }
                                    let me = self.clone();
                                    // If it failed, it is compared at the next connection.
                                    tokio::spawn(async move {
                                        me.refresh_backup_server().await.ok();
                                        me.refresh_calls().await.ok();
                                        me.refresh_presence().await.ok();
                                        me.refresh_profiles().await.ok();
                                        me.ask_missing_keys().ok();
                                    });
                                }
                                continue;
                            }
                            if let Ok(item) = serde_json::from_str::<StreamItem>(&t) {
                                let taken = tokio::time::Instant::now();
                                // An error in one event does not break the stream.
                                if let Err(e) = self.handle(item.event).await {
                                    journal::add("Connection", format!("an event is not taken: {e}"));
                                }
                                if taken.elapsed() > SLOW_EVENT {
                                    journal::add(
                                        "Connection",
                                        format!("an event took {} ms", taken.elapsed().as_millis()),
                                    );
                                }
                                if let Some(pos) = item.pos {
                                    self.inner.store.kv_set_i64(POS, pos)?;
                                }
                            }
                        }
                        Message::Close(frame) => {
                            journal::add(
                                "Connection",
                                match &frame {
                                    Some(f) => format!("closed by the server: {} {}", f.code, f.reason),
                                    None => "closed by the server".to_owned(),
                                },
                            );
                            let auth = frame.is_some_and(|f| f.code == CloseCode::from(CLOSE_AUTH));
                            return Ok((if auth { Ended::LoggedOut } else { Ended::Lost }, ready));
                        }
                        _ => {}
                    }
                }
            }
        }
    }

    /// Parsing one event of the stream.
    pub(super) async fn handle(&self, event: Event) -> CoreResult<()> {
        let s = &self.inner.store;
        match event {
            Event::Event { event } => {
                let room_id = event.room_id.clone();
                self.ingest(&event, true).await?;
                if event.kind == koksha_proto::room::event_type::REDACT
                    && self.deletions_gathered(&room_id)
                {
                    return Ok(());
                }
                self.emit(ClientUpdate::timeline(&room_id));
                self.emit(ClientUpdate::of(UpdateKind::Rooms));
            }
            Event::Room { room } => {
                if let Some(p) = &room.peer {
                    self.fetch_missing_profiles(vec![p.clone()]);
                }
                s.put_room(&room)?;
                self.emit(ClientUpdate::of(UpdateKind::Rooms));
            }
            Event::RoomRemoved { room_id, by } => {
                if let Some(by) = by.filter(|b| *b != self.inner.me)
                    && let Some(room) = self.room(&room_id)?
                {
                    self.emit(ClientUpdate {
                        room_id: Some(room_id.clone()),
                        title: Some(room.title),
                        body: Some(self.display_name(&by)),
                        users: vec![by],
                        ..ClientUpdate::of(UpdateKind::RoomDeleted)
                    });
                }
                s.remove_room(&room_id)?;
                self.emit(ClientUpdate::of(UpdateKind::Rooms));
            }
            Event::Read { room_id, user, seq } => {
                if user == self.inner.me {
                    s.set_read(&room_id, seq)?;
                    self.emit(ClientUpdate::of(UpdateKind::Rooms));
                } else if s.set_others_read(&room_id, seq)? {
                    self.emit(ClientUpdate::timeline(&room_id));
                    // The ticks of the last message in the list of chats too.
                    self.emit(ClientUpdate::of(UpdateKind::Rooms));
                }
            }
            Event::Presence { presence } => self.set_presence(vec![presence]),
            Event::Typing { room_id, user, on } => {
                let users = {
                    let mut t = self.inner.typing.lock().unwrap_or_else(|e| e.into_inner());
                    let list = t.entry(room_id.clone()).or_default();
                    list.retain(|u| *u != user);
                    if on && user != self.inner.me {
                        list.push(user);
                    }
                    list.clone()
                };
                self.emit(ClientUpdate::typing(&room_id, users));
            }
            Event::Profile { user } => {
                let me = self.clone();
                tokio::spawn(async move { me.update_profile_of(&user).await.ok() });
            }
            Event::Contacts => {
                self.emit(ClientUpdate::of(UpdateKind::Contacts));
                // A new contact could have been online before we met.
                let me = self.clone();
                tokio::spawn(async move { me.refresh_presence().await.ok() });
            }
            Event::Prefs => {
                let me = self.clone();
                tokio::spawn(async move { me.refresh_prefs().await.ok() });
            }
            Event::ToDevice {
                sender,
                sender_device,
                device_id,
                content,
            } => {
                if device_id != self.inner.crypto.device_id() {
                    return Ok(());
                }
                let received = again_after_a_break(|| {
                    self.inner
                        .crypto
                        .handle_to_device(&sender, &sender_device, &content)
                });
                match received.await? {
                    ToDevice::RoomKey(session) => {
                        self.retry_decrypt(&[session])?;
                        self.backup_soon();
                    }
                    ToDevice::RoomKeyRequest {
                        sender,
                        sender_device,
                        content,
                    } => {
                        let me = self.clone();
                        tokio::spawn(async move {
                            me.answer_key_request(&sender, &sender_device, &content)
                                .await
                                .ok()
                        });
                    }
                    ToDevice::HistoryRequest {
                        sender,
                        sender_device,
                        content,
                    } => {
                        let me = self.clone();
                        tokio::spawn(async move {
                            me.answer_history_request(&sender, &sender_device, &content)
                                .await
                                .ok()
                        });
                    }
                    ToDevice::HistoryGrant { sender, content } => {
                        self.take_history_grant(&sender, &content)?
                    }
                    ToDevice::HistoryShare(content) => self.take_history(&content)?,
                    ToDevice::CallKey {
                        sender,
                        sender_device,
                        key,
                    } => {
                        again_after_a_break(|| {
                            self.accept_call_key(sender.clone(), sender_device.clone(), key.clone())
                        })
                        .await?;
                    }
                    ToDevice::Secret {
                        sender,
                        sender_device,
                        content,
                    } => self.accept_secret(&sender, &sender_device, &content),
                    ToDevice::P2p {
                        sender,
                        sender_device,
                        content,
                    } => self.accept_p2p((sender, sender_device), content),
                    ToDevice::Other => {}
                }
            }
            Event::Call { room_id, call } => self.set_call(&room_id, call),
            Event::CallDeclined {
                room_id,
                call_id,
                user,
            } => self.emit(ClientUpdate {
                room_id: Some(room_id),
                call_id: Some(call_id),
                users: vec![user],
                ..ClientUpdate::of(UpdateKind::CallDeclined)
            }),
            Event::KeysLow { device_id, count } => {
                if device_id == self.inner.crypto.device_id() {
                    self.inner.crypto.upload_one_time_keys(count, false).await?;
                }
            }
            // The other person has moved: the server has already rewritten contacts and groups, the
            // client only fetches the profile of the new address and refreshes the lists.
            Event::Moved { to, .. } => {
                self.fetch_missing_profiles(vec![to]);
                self.emit(ClientUpdate::of(UpdateKind::Contacts));
                self.emit(ClientUpdate::of(UpdateKind::Rooms));
            }
            Event::Deleted { user, erased } => self.account_deleted(&user, erased)?,
            Event::ServerNotice { .. } => {}
        }
        Ok(())
    }

    /// Sends new room keys to the backup on the server (in the background).
    pub(super) fn backup_soon(&self) {
        let me = self.clone();
        super::runtime().spawn(async move {
            let _ = me.inner.crypto.upload_backup().await;
        });
    }

    /// Send new room keys to the backup at once (for example, before logging out).
    pub async fn sync_key_backup(&self) -> CoreResult<()> {
        self.inner.crypto.upload_backup().await
    }

    /// A message into the open WebSocket; lost if there is no connection.
    pub(super) fn send_ws(&self, msg: ClientMessage) {
        if let Some(tx) = self
            .inner
            .ws_tx
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .as_ref()
        {
            let _ = tx.send(msg);
        }
    }

    /// "Typing…" in a room.
    pub fn send_typing(&self, room_id: &str, on: bool) {
        self.send_ws(ClientMessage::Typing {
            room_id: room_id.to_owned(),
            on,
        });
    }
}

/// A key comes once: if the server could not be asked about its sender, the key would be lost.
/// Repeats the request after a short wait.
async fn again_after_a_break<T, F: Future<Output = CoreResult<T>>>(
    mut f: impl FnMut() -> F,
) -> CoreResult<T> {
    use koksha_proto::ErrorCode::{RateLimited, Unavailable};
    for wait in [500, 1500, 3000] {
        match f().await {
            Err(e)
                if e.kind == CoreErrorKind::Network
                    || matches!(e.api_code, Some(RateLimited | Unavailable)) =>
            {
                tokio::time::sleep(Duration::from_millis(wait)).await;
            }
            done => return done,
        }
    }
    f().await
}

fn unauthorized(e: &CoreError) -> bool {
    e.kind == CoreErrorKind::Api && e.api_code == Some(koksha_proto::ErrorCode::Unauthorized)
}

fn json<T: serde::Serialize>(v: &T) -> String {
    serde_json::to_string(v).unwrap_or_default()
}
