//! A message whose key has not come (spec 05 §5.3.1): the device asks the sender's device for the
//! key, and the sender gives it to those who could read the message.

use std::time::Duration;

use koksha_proto::room::{RoomEvent, event_type};
use serde_json::{Value, json};

use super::Client;
use crate::e2ee::{ROOM_KEY_REQUEST_TYPE, ROOM_KEY_SHARE_TYPE, megolm_sender};
use crate::error::CoreResult;
use crate::store::now_ms;

/// The key usually comes a moment later than the message.
const KEY_WAIT: Duration = Duration::from_secs(3);
/// Older messages are not asked about: their senders have most likely lost the session.
const ASK_AGE_MS: i64 = 7 * 24 * 3600 * 1000;
/// At most this many sessions in one run.
const ASK_MAX: usize = 50;

fn field<'a>(v: &'a Value, k: &str) -> &'a str {
    v.get(k).and_then(Value::as_str).unwrap_or_default()
}

/// Encrypted content of a message or of an edit.
fn encrypted(ev: &RoomEvent) -> Option<&Value> {
    match ev.kind.as_str() {
        event_type::MESSAGE => Some(&ev.content),
        event_type::EDIT => ev.content.get("new_content"),
        _ => None,
    }
}

impl Client {
    /// Ask for the key of an event if it does not come by itself.
    pub(super) fn ask_key_later(&self, ev: &RoomEvent) {
        if now_ms() - ev.origin_ts > ASK_AGE_MS {
            return;
        }
        let Some((session, device)) = encrypted(ev).and_then(megolm_sender) else {
            return;
        };
        {
            let mut asked = self
                .inner
                .keys_asked
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            if asked.len() >= ASK_MAX || !asked.insert(session.clone()) {
                return;
            }
        }
        let me = self.clone();
        let (room_id, event_id, sender) =
            (ev.room_id.clone(), ev.event_id.clone(), ev.sender.clone());
        super::runtime().spawn(async move {
            tokio::time::sleep(KEY_WAIT).await;
            let crypto = &me.inner.crypto;
            if crypto.has_session(&session).unwrap_or(true) {
                return;
            }
            let request =
                json!({ "room_id": room_id, "session_id": session, "event_id": event_id });
            let sent = crypto
                .send_typed(ROOM_KEY_REQUEST_TYPE, &sender, Some(&device), &request)
                .await;
            // Not sent: ask again with the next message or after a restart.
            if sent.is_ok_and(|to| !to.is_empty()) {
                return;
            }
            me.inner
                .keys_asked
                .lock()
                .unwrap_or_else(|e| e.into_inner())
                .remove(&session);
        });
    }

    /// Messages that still wait for a key since the last run.
    pub(super) fn ask_missing_keys(&self) -> CoreResult<()> {
        for ev in self.inner.store.waiting_since(now_ms() - ASK_AGE_MS)? {
            self.ask_key_later(&ev);
        }
        Ok(())
    }

    /// Another device asks for the key of my message.
    pub(super) async fn answer_key_request(
        &self,
        sender: &str,
        sender_device: &str,
        request: &Value,
    ) -> CoreResult<()> {
        let (room_id, session) = (field(request, "room_id"), field(request, "session_id"));
        let Some(ev) = self.inner.store.event(field(request, "event_id"))? else {
            return Ok(());
        };
        let mine = ev.room_id == room_id
            && ev.sender == self.inner.me
            && encrypted(&ev).and_then(megolm_sender)
                == Some((session.to_owned(), self.inner.crypto.device_id().to_owned()));
        if !mine || !self.could_read(sender, &ev).await? {
            return Ok(());
        }
        let content = encrypted(&ev).unwrap_or(&Value::Null);
        let Some(key) = self.inner.crypto.export_from(content)? else {
            return Ok(());
        };
        self.inner
            .crypto
            .send_typed(
                ROOM_KEY_SHARE_TYPE,
                sender,
                Some(sender_device),
                &json!({ "room_id": room_id, "session_id": session, "session_key": key }),
            )
            .await?;
        Ok(())
    }

    /// Whether a person is in the room now and was in it when the event was sent: newcomers do not
    /// get what was written before them.
    async fn could_read(&self, user: &str, ev: &RoomEvent) -> CoreResult<bool> {
        if user == self.inner.me {
            return Ok(true);
        }
        let state = self.fetch_members(&ev.room_id).await?;
        let here = |m: &koksha_proto::room::RoomMember| {
            m.user == user && super::rooms::active(m.membership)
        };
        if !state.members.iter().any(here) {
            return Ok(false);
        }
        // A change of the role is written as "join" too, so what matters is the last change
        // before the event.
        let mut later = false;
        let mut before = None;
        for m in self.inner.store.member_events(&ev.room_id)? {
            if field(&m.content, "user") != user {
                continue;
            }
            if m.seq < ev.seq {
                before = Some(field(&m.content, "membership") == "join");
            } else {
                later = true;
            }
        }
        // Nothing before the event but something after it: most likely they joined later.
        Ok(before.unwrap_or(!later))
    }
}
