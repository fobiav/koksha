//! Rooms: summaries (`RoomSummary`) and members (`RoomState`). In version 0 group names are open on
//! the server too, so they are stored as they are.

use koksha_proto::room::{RoomState, RoomSummary};
use rusqlite::{OptionalExtension, params};

use super::Store;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

fn json_err(e: serde_json::Error) -> CoreError {
    CoreError::new(CoreErrorKind::Storage, e.to_string())
}

impl Store {
    pub fn put_room(&self, room: &RoomSummary) -> CoreResult<()> {
        let json = serde_json::to_string(room).map_err(json_err)?;
        let ts = room.last_event.as_ref().map_or(0, |e| e.origin_ts);
        self.db().execute(
            "INSERT INTO rooms (room_id, summary, last_ts) VALUES (?1, ?2, ?3)
             ON CONFLICT(room_id) DO UPDATE SET summary = excluded.summary, archived = 0,
                 last_ts = max(rooms.last_ts, excluded.last_ts)",
            params![room.room_id, json, ts],
        )?;
        Ok(())
    }

    /// Replaces the whole list of rooms (after `GET /rooms`).
    pub fn replace_rooms(&self, rooms: &[RoomSummary]) -> CoreResult<()> {
        let keep: Vec<&str> = rooms.iter().map(|r| r.room_id.as_str()).collect();
        for id in self.room_ids()? {
            if !keep.contains(&id.as_str()) {
                self.remove_room(&id)?;
            }
        }
        rooms.iter().try_for_each(|r| self.put_room(r))
    }

    fn room_ids(&self) -> CoreResult<Vec<String>> {
        let db = self.db();
        let mut st = db.prepare("SELECT room_id FROM rooms WHERE archived = 0")?;
        let ids = st.query_map([], |r| r.get(0))?.collect::<Result<_, _>>()?;
        Ok(ids)
    }

    pub fn room(&self, room_id: &str) -> CoreResult<Option<RoomSummary>> {
        let s: Option<String> = self
            .db()
            .query_row(
                "SELECT summary FROM rooms WHERE room_id = ?1",
                [room_id],
                |r| r.get(0),
            )
            .optional()?;
        s.map(|s| serde_json::from_str(&s).map_err(json_err))
            .transpose()
    }

    /// Rooms by last activity.
    pub fn rooms(&self) -> CoreResult<Vec<RoomSummary>> {
        let db = self.db();
        let mut st = db.prepare("SELECT summary FROM rooms ORDER BY last_ts DESC, room_id")?;
        let rows: Vec<String> = st.query_map([], |r| r.get(0))?.collect::<Result<_, _>>()?;
        rows.iter()
            .map(|s| serde_json::from_str(s).map_err(json_err))
            .collect()
    }

    /// Updates a room on a new event: time, last event, unread count.
    pub fn touch_room(
        &self,
        room_id: &str,
        event: &koksha_proto::room::RoomEvent,
        unread: bool,
    ) -> CoreResult<()> {
        let Some(mut room) = self.room(room_id)? else {
            return Ok(());
        };
        if room.last_event.as_ref().is_none_or(|e| e.seq < event.seq) {
            room.last_event = Some(event.clone());
        }
        if unread && event.seq > room.read_seq {
            room.unread = room.unread.saturating_add(1);
        }
        self.put_room(&room)
    }

    /// The last event of a room is kept in its summary too: erases the ones of `sender` there.
    pub(super) fn erase_last_of(&self, sender: &str) -> CoreResult<()> {
        for mut room in self.rooms()? {
            let archived = self.is_archived(&room.room_id);
            if let Some(last) = room.last_event.as_mut()
                && last.sender == sender
                && matches!(last.kind.as_str(), "message" | "edit" | "reaction")
                && !archived
            {
                last.redacted = true;
                last.content = serde_json::json!({});
                self.put_room(&room)?;
            }
        }
        Ok(())
    }

    pub fn set_read(&self, room_id: &str, seq: i64) -> CoreResult<()> {
        let Some(mut room) = self.room(room_id)? else {
            return Ok(());
        };
        if seq > room.read_seq {
            room.read_seq = seq;
            room.unread = 0;
            self.put_room(&room)?;
        }
        Ok(())
    }

    /// Moves others' read mark forward. `true` if it changed.
    pub fn set_others_read(&self, room_id: &str, seq: i64) -> CoreResult<bool> {
        let Some(mut room) = self.room(room_id)? else {
            return Ok(false);
        };
        if seq <= room.others_read_seq {
            return Ok(false);
        }
        room.others_read_seq = seq;
        self.put_room(&room)?;
        Ok(true)
    }

    pub fn remove_room(&self, room_id: &str) -> CoreResult<()> {
        let db = self.db();
        db.execute("DELETE FROM rooms WHERE room_id = ?1", [room_id])?;
        db.execute("DELETE FROM events WHERE room_id = ?1", [room_id])?;
        db.execute("DELETE FROM reactions WHERE room_id = ?1", [room_id])?;
        db.execute("DELETE FROM pending WHERE room_id = ?1", [room_id])?;
        db.execute(
            "DELETE FROM outbound_sessions WHERE room_id = ?1",
            [room_id],
        )?;
        db.execute(
            "DELETE FROM kv WHERE key = 'history.grant.' || ?1",
            [room_id],
        )?;
        Ok(())
    }

    pub fn put_members(&self, state: &RoomState) -> CoreResult<()> {
        let json = serde_json::to_string(state).map_err(json_err)?;
        self.db().execute(
            "UPDATE rooms SET members = ?2 WHERE room_id = ?1",
            params![state.room_id, json],
        )?;
        Ok(())
    }

    pub fn members(&self, room_id: &str) -> CoreResult<Option<RoomState>> {
        let s: Option<Option<String>> = self
            .db()
            .query_row(
                "SELECT members FROM rooms WHERE room_id = ?1",
                [room_id],
                |r| r.get(0),
            )
            .optional()?;
        s.flatten()
            .map(|s| serde_json::from_str(&s).map_err(json_err))
            .transpose()
    }
}
