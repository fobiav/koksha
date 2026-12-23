//! Scheduled and disappearing messages (spec 03 §3.4.2). Silent ones are just the `silent` field in
//! the content, see `timeline.rs`.

use koksha_proto::room::{
    RoomEvent, ScheduleRequest, ScheduledList, ScheduledMessage, ViewedResponse, event_type,
};
use serde_json::{Value, json};

use super::timeline::{has_attachments, message_text};
use super::{Attachment, Client, ClientUpdate, ScheduledItem, SendOptions, UpdateKind};
use crate::crypto::random_id;
use crate::error::{CoreError, CoreResult, ErrorCode};
use crate::net::Method;

impl Client {
    /// Schedule a message: the server sends it at `send_at` (ms).
    #[allow(clippy::too_many_arguments)]
    pub async fn schedule_message(
        &self,
        room_id: &str,
        text: &str,
        reply_to: Option<String>,
        quote: Option<String>,
        attachments: Vec<Attachment>,
        options: SendOptions,
        send_at: i64,
    ) -> CoreResult<ScheduledItem> {
        let content =
            self.message_content(room_id, text, reply_to, quote, &attachments, &options)?;
        let inner = json!({ "type": event_type::MESSAGE, "content": content });
        let enc = self.encrypt_for(room_id, &inner).await?;
        self.backup_soon();
        let msg: ScheduledMessage = self
            .inner
            .api
            .send(
                Method::PUT,
                &["rooms", room_id, "schedule", &random_id()],
                &ScheduleRequest {
                    kind: event_type::MESSAGE.to_owned(),
                    content: enc,
                    send_at,
                },
            )
            .await?;
        self.emit(scheduled_update(room_id));
        Ok(self.scheduled_item(&msg))
    }

    /// Own scheduled messages (all or of one room), by sending time.
    pub async fn scheduled(&self, room_id: Option<String>) -> CoreResult<Vec<ScheduledItem>> {
        let list: ScheduledList = self.inner.api.get(&["scheduled"], &[]).await?;
        Ok(list
            .scheduled
            .iter()
            .filter(|m| room_id.as_ref().is_none_or(|r| *r == m.room_id))
            .map(|m| self.scheduled_item(m))
            .collect())
    }

    /// Cancel a scheduled one.
    pub async fn cancel_scheduled(&self, id: &str, room_id: &str) -> CoreResult<()> {
        self.inner
            .api
            .call::<()>(Method::DELETE, &["scheduled", id], None)
            .await?;
        self.emit(scheduled_update(room_id));
        Ok(())
    }

    /// Send a scheduled one now, without waiting.
    pub async fn send_scheduled_now(&self, id: &str, room_id: &str) -> CoreResult<()> {
        let list: ScheduledList = self.inner.api.get(&["scheduled"], &[]).await?;
        let content = list
            .scheduled
            .iter()
            .find(|m| m.id == id)
            .and_then(|m| self.scheduled_body(m))
            .and_then(|b| b.get("content").cloned())
            .ok_or_else(|| CoreError::api(ErrorCode::NotFound, "the scheduled message is gone"))?;
        self.cancel_scheduled(id, room_id).await?;
        self.queue_message(room_id, content)?;
        Ok(())
    }

    fn scheduled_body(&self, m: &ScheduledMessage) -> Option<Value> {
        // An own message is decrypted with the own incoming copy of the session.
        let probe = RoomEvent {
            event_id: m.id.clone(),
            room_id: m.room_id.clone(),
            sender: self.inner.me.clone(),
            kind: m.kind.clone(),
            content: m.content.clone(),
            origin_ts: m.created_at,
            seq: 0,
            redacted: false,
        };
        self.inner.crypto.decrypt_room(&probe).ok().flatten()
    }

    fn scheduled_item(&self, m: &ScheduledMessage) -> ScheduledItem {
        let body = self.scheduled_body(m);
        ScheduledItem {
            id: m.id.clone(),
            room_id: m.room_id.clone(),
            send_at: m.send_at,
            text: body.as_ref().and_then(message_text),
            has_attachments: body.as_ref().is_some_and(has_attachments),
        }
    }

    /// I opened a disappearing message: the server starts the timer. Returns when it disappears (a
    /// repeat returns the time already set).
    pub async fn message_viewed(&self, room_id: &str, event_id: &str) -> CoreResult<i64> {
        if let Some(at) = self.expiry_of(event_id) {
            return Ok(at);
        }
        let r: ViewedResponse = self
            .inner
            .api
            .send(
                Method::POST,
                &["rooms", room_id, "events", event_id, "viewed"],
                &json!({}),
            )
            .await?;
        self.inner
            .expiry
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .insert(event_id.to_owned(), r.expires_at);
        self.emit(ClientUpdate::timeline(room_id));
        Ok(r.expires_at)
    }

    pub(super) fn expiry_of(&self, event_id: &str) -> Option<i64> {
        self.inner
            .expiry
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .get(event_id)
            .copied()
    }
}

fn scheduled_update(room_id: &str) -> ClientUpdate {
    ClientUpdate {
        room_id: Some(room_id.to_owned()),
        ..ClientUpdate::of(UpdateKind::Scheduled)
    }
}
