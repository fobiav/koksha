//! Pinned messages (spec 03 §3.4.4): the server keeps the list.

use koksha_proto::room::{PinsResponse, event_type};
use serde_json::json;

use super::{Client, TimelineItem};
use crate::crypto::random_id;
use crate::error::CoreResult;

impl Client {
    /// Pinned messages of the room, recently pinned first.
    pub async fn pins(&self, room_id: &str) -> CoreResult<Vec<TimelineItem>> {
        if self.inner.store.is_archived(room_id) {
            return Ok(Vec::new());
        }
        let r: PinsResponse = self.inner.api.get(&["rooms", room_id, "pins"], &[]).await?;
        let senders = r.events.iter().map(|e| e.sender.clone()).collect();
        self.fetch_missing_profiles(senders);
        r.events
            .iter()
            .filter(|e| !self.inner.store.is_dismissed(&e.event_id).unwrap_or(false))
            .map(|e| self.item_of_event(e))
            .collect()
    }

    /// Pin or unpin a message.
    pub async fn pin_message(&self, room_id: &str, event_id: &str, on: bool) -> CoreResult<()> {
        self.send_raw(
            room_id,
            &random_id(),
            event_type::PIN,
            json!({ "target": event_id, "on": on }),
        )
        .await
        .map(|_| ())
    }
}
