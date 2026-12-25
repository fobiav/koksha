//! Chats for extensions (`crate::ext`): new messages out, reactions and messages in. Disappearing
//! and secret messages never go to extensions.

use std::collections::HashMap;

use koksha_proto::encoding::b64_encode;
use koksha_proto::room::{RoomEvent, event_type};
use serde_json::{Value, json};
use sha2::{Digest, Sha256};
use tokio::sync::broadcast;

use super::timeline::{is_disappearing, str_field, text_content, ttl_of};
use super::{Client, RoomKind};
use crate::error::CoreResult;
use crate::ext::{Chats, Fresh};

/// After a long absence extensions hear only about the newest messages.
const MISSED_MAX: usize = 200;

/// Messages on their way to extensions.
pub(super) struct FreshMessages {
    out: broadcast::Sender<Fresh>,
    /// Their key has not come yet (`event_id` → missed).
    waiting: std::sync::Mutex<HashMap<String, bool>>,
}

impl Default for FreshMessages {
    fn default() -> Self {
        Self {
            out: broadcast::channel(256).0,
            waiting: std::sync::Mutex::default(),
        }
    }
}

fn store_key(extension: &str, room: &str) -> String {
    format!("{}{room}", store_prefix(extension))
}

fn store_prefix(extension: &str) -> String {
    format!("ext:{extension}:")
}

impl Client {
    /// New messages from now on.
    pub fn fresh_messages(&self) -> broadcast::Receiver<Fresh> {
        self.inner.fresh.out.subscribe()
    }

    fn waiting_fresh(&self) -> std::sync::MutexGuard<'_, HashMap<String, bool>> {
        self.inner
            .fresh
            .waiting
            .lock()
            .unwrap_or_else(|e| e.into_inner())
    }

    /// A message has arrived; without a body it is told when its key comes.
    pub(super) fn tell_extensions(&self, ev: &RoomEvent, body: Option<&Value>, missed: bool) {
        if self.inner.fresh.out.receiver_count() == 0 || ev.kind != event_type::MESSAGE {
            return;
        }
        let Some(body) = body else {
            let mut waiting = self.waiting_fresh();
            if waiting.len() < MISSED_MAX {
                waiting.insert(ev.event_id.clone(), missed);
            }
            return;
        };
        if let Some(m) = self.fresh(ev, body, missed) {
            let _ = self.inner.fresh.out.send(m);
        }
    }

    pub(super) fn tell_extensions_missed(&self, events: &[RoomEvent]) {
        let from = events.len().saturating_sub(MISSED_MAX);
        for ev in &events[from..] {
            let s = &self.inner.store;
            if s.is_present(&ev.event_id).unwrap_or(false) {
                let body = s.event_body(&ev.event_id).ok().flatten().map(|(_, b)| b);
                self.tell_extensions(ev, body.as_ref(), true);
            }
        }
    }

    pub(super) fn tell_extensions_decrypted(&self, ev: &RoomEvent, body: &Value) {
        let missed = self.waiting_fresh().remove(&ev.event_id);
        if let Some(missed) = missed {
            self.tell_extensions(ev, Some(body), missed);
        }
    }

    /// `None`: not for extensions (disappearing or sent by an extension, so that two of them never
    /// answer each other without end).
    fn fresh(&self, ev: &RoomEvent, body: &Value, missed: bool) -> Option<Fresh> {
        let c = body.get("content")?;
        if str_field(body, "type") != Some(event_type::MESSAGE)
            || is_disappearing(body)
            || ttl_of(&ev.content).is_some()
            || c.get("ext").is_some()
        {
            return None;
        }
        let files = c.get("attachments").and_then(Value::as_array);
        Some(Fresh {
            id: ev.event_id.clone(),
            room_id: ev.room_id.clone(),
            sender_name: self.display_name(&ev.sender),
            sender: ev.sender.clone(),
            text: str_field(c, "body").unwrap_or_default().to_owned(),
            mine: ev.sender == self.inner.me,
            ts: ev.origin_ts,
            files: files
                .into_iter()
                .flatten()
                .map(|a| str_field(a, "name").unwrap_or_default().to_owned())
                .collect(),
            sticker: super::stickers::sticker_of(c).map(|(_, _, emoji)| emoji.unwrap_or_default()),
            missed,
        })
    }

    /// The message whose menu the person has opened.
    pub fn message_for_extension(&self, event_id: &str) -> CoreResult<Option<Fresh>> {
        let s = &self.inner.store;
        let body = s.event_body(event_id)?.map(|(_, b)| b);
        Ok(match (s.event(event_id)?, body) {
            (Some(ev), Some(body)) => self.fresh(&ev, &body, false),
            _ => None,
        })
    }
}

impl Chats for Client {
    fn kind(&self, room: &str) -> &'static str {
        match self.inner.store.room(room).ok().flatten().map(|r| r.kind) {
            Some(RoomKind::Group) => "group",
            Some(RoomKind::Channel | RoomKind::Space) => "channel",
            Some(RoomKind::Saved) => "saved",
            _ => "dm",
        }
    }

    fn title(&self, room: &str) -> String {
        self.room(room)
            .ok()
            .flatten()
            .map_or_else(String::new, |r| r.title)
    }

    fn react(&self, room: &str, message: &str, emoji: &str) -> Result<(), String> {
        let s = &self.inner.store;
        let here = s
            .event(message)
            .ok()
            .flatten()
            .is_some_and(|e| e.room_id == room && e.kind == event_type::MESSAGE);
        if !here {
            return Err("there is no such message in this chat".into());
        }
        let there = s.own_reaction(message, &self.inner.me, emoji);
        if there.map_err(|e| e.message)?.is_some() {
            return Ok(());
        }
        // The same id every time: a second device does not add it twice, and a reaction the person
        // has removed does not come back.
        let id = Sha256::digest(format!("{message}\n{emoji}\n{}", self.inner.me));
        let (me, room, txn) = (self.clone(), room.to_owned(), b64_encode(&id[..12]));
        let content = json!({ "target": message, "key": emoji });
        super::runtime().spawn(async move {
            me.send_raw(&room, &txn, event_type::REACTION, content)
                .await
                .ok();
        });
        Ok(())
    }

    fn send(
        &self,
        room: &str,
        text: &str,
        reply: Option<String>,
        extension: &str,
    ) -> Result<(), String> {
        let mut content = text_content(text);
        content["ext"] = json!(extension);
        if let Some(r) = reply {
            content["reply_to"] = json!(r);
        }
        self.queue_message(room, content)
            .map(|_| ())
            .map_err(|e| e.message)
    }

    fn load(&self, extension: &str, room: &str) -> Option<Vec<u8>> {
        let s = &self.inner.store;
        let sealed = s.kv_get(&store_key(extension, room)).ok()??;
        s.open_sealed(&sealed).ok()
    }

    fn save(&self, extension: &str, room: &str, bytes: &[u8]) -> Result<(), String> {
        let s = &self.inner.store;
        s.kv_set(&store_key(extension, room), &s.seal(bytes))
            .map_err(|e| e.message)
    }

    fn forget(&self, extension: &str) {
        self.inner.store.kv_forget(&store_prefix(extension)).ok();
    }
}
