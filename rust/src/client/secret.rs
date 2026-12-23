//! Secret chats (spec 03 §3.10): two devices talk directly over Olm (`to_device` of type `secret`).
//! Nothing is written to the server or the device database: everything lives in memory while the
//! chat is open. The chat closes when someone closes it or their device disappears (no `ping` for
//! longer than [`PEER_TIMEOUT_MS`]).

use std::collections::HashMap;
use std::path::Path;
use std::time::Duration;

use serde_json::{Value, json};

use super::timeline::{attachment_json, parse_attachment};
use super::{Client, ClientUpdate, SecretChatItem, SecretMessage, SecretState, UpdateKind};
use crate::crypto::random_id;
use crate::e2ee::SECRET_TYPE;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::store::now_ms;

/// How often an open chat reminds the other side that the device is there.
const PING_EVERY: Duration = Duration::from_secs(30);
/// How long to wait for news from the other device before closing the chat.
pub const PEER_TIMEOUT_MS: i64 = 100_000;
/// Message length, characters.
const MAX_TEXT: usize = 4096;
/// Disappearing time: from 1 s to a day.
const TTL_RANGE: std::ops::RangeInclusive<u32> = 1..=86_400;

/// A secret chat in memory.
#[derive(Debug, Clone)]
pub(super) struct SecretChat {
    peer: String,
    /// The other person's device in the conversation (after consent).
    device: Option<String>,
    /// The other person's devices that got the invitation (for `close` to the extra ones).
    invited: Vec<String>,
    state: SecretState,
    messages: Vec<SecretMessage>,
    unread: u32,
    started_at: i64,
    heard_at: i64,
}

impl SecretChat {
    /// Closes the chat and returns its messages (to erase files).
    fn close(&mut self) -> Vec<SecretMessage> {
        self.state = SecretState::Closed;
        self.unread = 0;
        std::mem::take(&mut self.messages)
    }
}

pub(super) type SecretChats = HashMap<String, SecretChat>;

fn bad(msg: &str) -> CoreError {
    CoreError::new(CoreErrorKind::InvalidAddress, msg)
}

fn closed() -> CoreError {
    CoreError::new(CoreErrorKind::InvalidAddress, "the secret chat is closed")
}

impl Client {
    fn secrets(&self) -> std::sync::MutexGuard<'_, SecretChats> {
        self.inner.secrets.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn emit_secret(&self, chat_id: &str) {
        self.emit(ClientUpdate {
            room_id: Some(chat_id.to_owned()),
            ..ClientUpdate::of(UpdateKind::Secret)
        });
    }

    /// Secret chats, newest first (closed ones until dismissed).
    pub fn secret_chats(&self) -> Vec<SecretChatItem> {
        let mut list: Vec<SecretChatItem> = self
            .secrets()
            .iter()
            .map(|(id, c)| SecretChatItem {
                chat_id: id.clone(),
                peer: c.peer.clone(),
                peer_name: String::new(),
                state: c.state,
                unread: c.unread,
                started_at: c.started_at,
                code: match (&c.device, c.state) {
                    (Some(d), SecretState::Open) => self.inner.crypto.verify_code(&c.peer, d),
                    _ => Vec::new(),
                },
            })
            .collect();
        for item in &mut list {
            item.peer_name = self.display_name(&item.peer);
        }
        list.sort_by_key(|c| std::cmp::Reverse(c.started_at));
        list
    }

    /// Messages of a chat without the disappeared ones; the unread count is reset.
    pub fn secret_messages(&self, chat_id: &str) -> Vec<SecretMessage> {
        let now = now_ms();
        let mut chats = self.secrets();
        let Some(c) = chats.get_mut(chat_id) else {
            return Vec::new();
        };
        let gone: Vec<_> = c
            .messages
            .extract_if(.., |m| m.expires_at.is_some_and(|t| t <= now))
            .collect();
        c.unread = 0;
        let left = c.messages.clone();
        drop(chats);
        self.erase_secret_files(&gone);
        left
    }

    /// Invite a person to a secret chat: the invitation goes to all their devices, the conversation
    /// continues with the one that agrees.
    pub async fn secret_open(&self, peer: &str) -> CoreResult<String> {
        if peer == self.inner.me {
            return Err(bad("a secret chat with yourself is not needed"));
        }
        // The server passes device messages only between people who share a room.
        self.open_dm(peer).await?;
        let chat_id = random_id();
        let sent = self
            .inner
            .crypto
            .send_typed(
                SECRET_TYPE,
                peer,
                None,
                &json!({"t": "open", "chat": chat_id}),
            )
            .await?;
        if sent.is_empty() {
            return Err(bad("the other person has no devices with keys"));
        }
        let now = now_ms();
        self.secrets().insert(
            chat_id.clone(),
            SecretChat {
                peer: peer.to_owned(),
                device: None,
                invited: sent,
                state: SecretState::Outgoing,
                messages: Vec::new(),
                unread: 0,
                started_at: now,
                heard_at: now,
            },
        );
        self.emit_secret(&chat_id);
        self.keep_alive();
        Ok(chat_id)
    }

    /// Accept an invitation.
    pub async fn secret_accept(&self, chat_id: &str) -> CoreResult<()> {
        let (peer, device) = {
            let chats = self.secrets();
            let c = chats.get(chat_id).ok_or_else(closed)?;
            if c.state != SecretState::Incoming {
                return Err(closed());
            }
            (c.peer.clone(), c.device.clone().ok_or_else(closed)?)
        };
        self.inner
            .crypto
            .send_typed(
                SECRET_TYPE,
                &peer,
                Some(&device),
                &json!({"t": "accept", "chat": chat_id}),
            )
            .await?;
        if let Some(c) = self.secrets().get_mut(chat_id) {
            c.state = SecretState::Open;
            c.heard_at = now_ms();
        }
        self.emit_secret(chat_id);
        self.keep_alive();
        Ok(())
    }

    /// Own files of disappeared messages and closed chats are erased from the server.
    fn erase_secret_files(&self, messages: &[SecretMessage]) {
        let uris: Vec<String> = messages
            .iter()
            .filter(|m| m.mine)
            .filter_map(|m| m.file.as_ref().map(|f| f.uri.clone()))
            .collect();
        if uris.is_empty() {
            return;
        }
        let me = self.clone();
        super::runtime().spawn(async move { me.delete_server_files(&uris).await.ok() });
    }

    /// The decrypted file of a message: only in memory, not written to disk.
    pub async fn secret_file(&self, chat_id: &str, id: &str) -> CoreResult<Vec<u8>> {
        let file = self
            .secrets()
            .get(chat_id)
            .and_then(|c| c.messages.iter().find(|m| m.id == id))
            .and_then(|m| m.file.clone())
            .ok_or_else(closed)?;
        self.download_bytes(&file).await
    }

    /// Send a message, possibly with a file `file` (path); `ttl`: disappears this many seconds
    /// after the other person sees it.
    pub async fn secret_send(
        &self,
        chat_id: &str,
        text: &str,
        ttl: Option<u32>,
        file: Option<&Path>,
    ) -> CoreResult<SecretMessage> {
        let text = text.trim();
        if (text.is_empty() && file.is_none()) || text.chars().count() > MAX_TEXT {
            return Err(bad("the message is empty or too long"));
        }
        if ttl.is_some_and(|t| !TTL_RANGE.contains(&t)) {
            return Err(bad("the disappearing time is from a second to a day"));
        }
        let (peer, device) = self.open_peer(chat_id)?;
        let file = match file {
            Some(path) => Some(self.upload_file(path).await?),
            None => None,
        };
        let msg = SecretMessage {
            id: random_id(),
            mine: true,
            text: text.to_owned(),
            ts: now_ms(),
            file,
            ttl,
            expires_at: None,
        };
        let mut payload = json!({
            "t": "msg", "chat": chat_id, "id": msg.id, "text": msg.text, "ts": msg.ts,
        });
        if let Some(t) = ttl {
            payload["ttl"] = json!(t);
        }
        if let Some(f) = &msg.file {
            payload["file"] = attachment_json(f);
        }
        let sent = self
            .inner
            .crypto
            .send_typed(SECRET_TYPE, &peer, Some(&device), &payload)
            .await?;
        if sent.is_empty() {
            self.erase_secret_files(std::slice::from_ref(&msg));
            self.close_local(chat_id);
            return Err(closed());
        }
        if let Some(c) = self.secrets().get_mut(chat_id) {
            c.messages.push(msg.clone());
        }
        self.emit_secret(chat_id);
        Ok(msg)
    }

    /// I saw a disappearing message: the countdown starts for me and for the author.
    pub async fn secret_viewed(&self, chat_id: &str, id: &str) -> CoreResult<()> {
        let expires = {
            let mut chats = self.secrets();
            let Some(c) = chats.get_mut(chat_id) else {
                return Ok(());
            };
            let Some(m) = c
                .messages
                .iter_mut()
                .find(|m| m.id == id && !m.mine && m.expires_at.is_none())
            else {
                return Ok(());
            };
            let Some(ttl) = m.ttl else {
                return Ok(());
            };
            let at = now_ms() + i64::from(ttl) * 1000;
            m.expires_at = Some(at);
            at
        };
        self.expire_at(chat_id, expires);
        self.emit_secret(chat_id);
        if let Ok((peer, device)) = self.open_peer(chat_id) {
            self.inner
                .crypto
                .send_typed(
                    SECRET_TYPE,
                    &peer,
                    Some(&device),
                    &json!({"t": "viewed", "chat": chat_id, "id": id}),
                )
                .await?;
        }
        Ok(())
    }

    /// Close a chat (or decline an invitation, or withdraw the own one). Messages are erased for
    /// both.
    pub async fn secret_close(&self, chat_id: &str) -> CoreResult<()> {
        let Some(c) = self.secrets().get(chat_id).cloned() else {
            return Ok(());
        };
        self.close_local(chat_id);
        let msg = json!({"t": "close", "chat": chat_id});
        let targets: Vec<String> = match (&c.device, c.state) {
            (Some(d), _) => vec![d.clone()],
            (None, SecretState::Outgoing) => c.invited.clone(),
            _ => Vec::new(),
        };
        for d in targets {
            let _ = self
                .inner
                .crypto
                .send_typed(SECRET_TYPE, &c.peer, Some(&d), &msg)
                .await;
        }
        Ok(())
    }

    /// Remove a closed chat from the list.
    pub fn secret_dismiss(&self, chat_id: &str) {
        let removed = {
            let mut chats = self.secrets();
            match chats.get(chat_id) {
                Some(c) if c.state == SecretState::Closed => chats.remove(chat_id).is_some(),
                _ => false,
            }
        };
        if removed {
            self.emit_secret(chat_id);
        }
    }

    /// Close all chats (logging out, stopping the app).
    pub async fn secret_close_all(&self) {
        let ids: Vec<String> = self.secrets().keys().cloned().collect();
        for id in ids {
            let _ = self.secret_close(&id).await;
        }
    }

    fn open_peer(&self, chat_id: &str) -> CoreResult<(String, String)> {
        let chats = self.secrets();
        let c = chats.get(chat_id).ok_or_else(closed)?;
        match (&c.device, c.state) {
            (Some(d), SecretState::Open) => Ok((c.peer.clone(), d.clone())),
            _ => Err(closed()),
        }
    }

    fn close_local(&self, chat_id: &str) {
        let gone = self
            .secrets()
            .get_mut(chat_id)
            .map(SecretChat::close)
            .unwrap_or_default();
        self.erase_secret_files(&gone);
        self.emit_secret(chat_id);
    }

    fn expire_at(&self, chat_id: &str, at: i64) {
        let me = self.clone();
        let chat_id = chat_id.to_owned();
        let wait = u64::try_from(at - now_ms()).unwrap_or(0);
        super::runtime().spawn(async move {
            tokio::time::sleep(Duration::from_millis(wait)).await;
            me.emit_secret(&chat_id);
        });
    }

    /// A secret chat message from the device `device` of the person `sender`.
    pub(super) fn accept_secret(&self, sender: &str, device: &str, content: &Value) {
        let field = |k: &str| content.get(k).and_then(Value::as_str);
        let (Some(kind), Some(chat_id)) = (field("t"), field("chat")) else {
            return;
        };
        if sender == self.inner.me {
            return;
        }
        let now = now_ms();
        let mut reply_close: Vec<String> = Vec::new();
        let mut expire: Option<i64> = None;
        let mut gone: Vec<SecretMessage> = Vec::new();
        let changed = {
            let mut chats = self.secrets();
            let known = chats.get(chat_id).map(|c| c.peer == sender);
            match (kind, known) {
                ("open", None) => {
                    chats.insert(
                        chat_id.to_owned(),
                        SecretChat {
                            peer: sender.to_owned(),
                            device: Some(device.to_owned()),
                            invited: Vec::new(),
                            state: SecretState::Incoming,
                            messages: Vec::new(),
                            unread: 0,
                            started_at: now,
                            heard_at: now,
                        },
                    );
                    true
                }
                (_, Some(true)) => {
                    let Some(c) = chats.get_mut(chat_id) else {
                        return;
                    };
                    let from_bound = c.device.as_deref() == Some(device);
                    match kind {
                        "accept" if c.state == SecretState::Outgoing => {
                            reply_close =
                                c.invited.iter().filter(|d| *d != device).cloned().collect();
                            c.device = Some(device.to_owned());
                            c.state = SecretState::Open;
                            c.heard_at = now;
                            true
                        }
                        "msg" if from_bound && c.state == SecretState::Open => {
                            let text = field("text").unwrap_or_default();
                            let id = field("id").unwrap_or_default();
                            let file = content.get("file").and_then(parse_attachment);
                            if (text.is_empty() && file.is_none())
                                || id.is_empty()
                                || c.messages.iter().any(|m| m.id == id)
                            {
                                return;
                            }
                            c.messages.push(SecretMessage {
                                id: id.to_owned(),
                                mine: false,
                                text: text.chars().take(MAX_TEXT).collect(),
                                ts: content.get("ts").and_then(Value::as_i64).unwrap_or(now),
                                file,
                                ttl: content
                                    .get("ttl")
                                    .and_then(Value::as_u64)
                                    .and_then(|t| u32::try_from(t).ok())
                                    .filter(|t| TTL_RANGE.contains(t)),
                                expires_at: None,
                            });
                            c.unread += 1;
                            c.heard_at = now;
                            true
                        }
                        "viewed" if from_bound => {
                            c.heard_at = now;
                            let id = field("id").unwrap_or_default();
                            match c
                                .messages
                                .iter_mut()
                                .find(|m| m.id == id && m.mine && m.expires_at.is_none())
                            {
                                Some(m) => {
                                    let at = now + i64::from(m.ttl.unwrap_or(0)) * 1000;
                                    m.expires_at = Some(at);
                                    expire = Some(at);
                                    true
                                }
                                None => false,
                            }
                        }
                        "ping" if from_bound => {
                            c.heard_at = now;
                            false
                        }
                        // The device in the conversation can close it, and before consent any
                        // device of the other person.
                        "close"
                            if from_bound
                                || c.device.is_none()
                                || c.state == SecretState::Incoming =>
                        {
                            gone = c.close();
                            true
                        }
                        _ => false,
                    }
                }
                _ => false,
            }
        };
        self.erase_secret_files(&gone);
        if let Some(at) = expire {
            self.expire_at(chat_id, at);
        }
        if changed {
            if kind == "open" || kind == "msg" {
                self.emit(ClientUpdate {
                    room_id: Some(chat_id.to_owned()),
                    title: Some(self.display_name(sender)),
                    body: Some(kind.to_owned()),
                    ..ClientUpdate::of(UpdateKind::Secret)
                });
            } else {
                self.emit_secret(chat_id);
            }
        }
        if !reply_close.is_empty() {
            let me = self.clone();
            let peer = sender.to_owned();
            let msg = json!({"t": "close", "chat": chat_id});
            super::runtime().spawn(async move {
                for d in reply_close {
                    let _ = me
                        .inner
                        .crypto
                        .send_typed(SECRET_TYPE, &peer, Some(&d), &msg)
                        .await;
                }
            });
        }
    }

    /// While there are open chats: `ping` to the other side every [`PING_EVERY`], those silent for
    /// longer than [`PEER_TIMEOUT_MS`] are closed. One task per client.
    fn keep_alive(&self) {
        {
            let mut running = self
                .inner
                .secret_pinger
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            if *running {
                return;
            }
            *running = true;
        }
        let me = self.clone();
        super::runtime().spawn(async move {
            loop {
                tokio::time::sleep(PING_EVERY).await;
                let now = now_ms();
                let (open, silent): (Vec<_>, Vec<_>) = {
                    let chats = me.secrets();
                    let live: Vec<(String, SecretChat)> = chats
                        .iter()
                        .filter(|(_, c)| c.state != SecretState::Closed)
                        .map(|(id, c)| (id.clone(), c.clone()))
                        .collect();
                    live.into_iter().partition(|(_, c)| {
                        now - c.heard_at < PEER_TIMEOUT_MS || c.state != SecretState::Open
                    })
                };
                for (id, _) in &silent {
                    me.close_local(id);
                }
                let mut any = false;
                for (id, c) in open {
                    any = true;
                    if let (SecretState::Open, Some(d)) = (c.state, &c.device) {
                        let _ = me
                            .inner
                            .crypto
                            .send_typed(
                                SECRET_TYPE,
                                &c.peer,
                                Some(d),
                                &json!({"t": "ping", "chat": id}),
                            )
                            .await;
                    }
                }
                if !any {
                    *me.inner
                        .secret_pinger
                        .lock()
                        .unwrap_or_else(|e| e.into_inner()) = false;
                    return;
                }
            }
        });
    }
}
