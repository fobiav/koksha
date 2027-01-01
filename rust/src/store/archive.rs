//! History kept after an account moves to another server: rooms of the old
//! address are copied into the new local database as a read-only archive.

use koksha_proto::room::{RoomKind, RoomSummary};
use rusqlite::params;

use super::Store;
use super::events::json_err;
use crate::error::CoreResult;

struct EventCopy {
    id: String,
    seq: i64,
    sender: String,
    kind: String,
    ts: i64,
    raw: String,
    body: Option<Vec<u8>>,
    redacted: bool,
    edited: bool,
}

struct ReactionCopy {
    id: String,
    target: String,
    sender: String,
    key: String,
}

impl Store {
    /// Copies conversations from `old` (database of the address `from`), own
    /// messages become written by `to`. Servers with channels stay behind:
    /// they belong to their owner's server. Returns ids of the copied rooms.
    pub fn import_archive(&self, old: &Store, from: &str, to: &str) -> CoreResult<Vec<String>> {
        let own = |sender: String| {
            if sender == from {
                to.to_owned()
            } else {
                sender
            }
        };
        let mut done = Vec::new();
        for room in old.rooms()? {
            if matches!(room.kind, RoomKind::Space | RoomKind::Channel) {
                continue;
            }
            let id = room.room_id.clone();
            let (events, reactions) = old.room_rows(&id)?;
            if events.is_empty() || self.room(&id)?.is_some() {
                continue;
            }
            self.put_archived(&room)?;
            let mut db = self.db();
            let tx = db.transaction()?;
            for e in events {
                // Bodies are sealed with the key of the old device.
                let body = e
                    .body
                    .map(|b| old.open_sealed(&b).map(|p| self.seal(&p)))
                    .transpose()?;
                tx.execute(
                    "INSERT OR IGNORE INTO events
                        (room_id, seq, event_id, sender, kind, origin_ts, raw, body, redacted, edited)
                     VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)",
                    params![
                        id, e.seq, e.id, own(e.sender), e.kind, e.ts, e.raw, body, e.redacted, e.edited
                    ],
                )?;
            }
            for r in reactions {
                tx.execute(
                    "INSERT OR IGNORE INTO reactions (event_id, room_id, target, sender, key)
                     VALUES (?1, ?2, ?3, ?4, ?5)",
                    params![r.id, id, r.target, own(r.sender), r.key],
                )?;
            }
            tx.commit()?;
            done.push(id);
        }
        Ok(done)
    }

    fn put_archived(&self, room: &RoomSummary) -> CoreResult<()> {
        let mut room = room.clone();
        room.unread = 0;
        room.proposals = 0;
        room.can_invite = false;
        room.can_create_channels = false;
        let json = serde_json::to_string(&room).map_err(json_err)?;
        let ts = room.last_event.as_ref().map_or(0, |e| e.origin_ts);
        self.db().execute(
            "INSERT OR IGNORE INTO rooms (room_id, summary, last_ts, archived) VALUES (?1, ?2, ?3, 1)",
            params![room.room_id, json, ts],
        )?;
        Ok(())
    }

    fn room_rows(&self, room_id: &str) -> CoreResult<(Vec<EventCopy>, Vec<ReactionCopy>)> {
        let db = self.db();
        let mut st = db.prepare(
            "SELECT event_id, seq, sender, kind, origin_ts, raw, body, redacted, edited
             FROM events WHERE room_id = ?1",
        )?;
        let events = st
            .query_map([room_id], |r| {
                Ok(EventCopy {
                    id: r.get(0)?,
                    seq: r.get(1)?,
                    sender: r.get(2)?,
                    kind: r.get(3)?,
                    ts: r.get(4)?,
                    raw: r.get(5)?,
                    body: r.get(6)?,
                    redacted: r.get(7)?,
                    edited: r.get(8)?,
                })
            })?
            .collect::<Result<_, _>>()?;
        let mut st =
            db.prepare("SELECT event_id, target, sender, key FROM reactions WHERE room_id = ?1")?;
        let reactions = st
            .query_map([room_id], |r| {
                Ok(ReactionCopy {
                    id: r.get(0)?,
                    target: r.get(1)?,
                    sender: r.get(2)?,
                    key: r.get(3)?,
                })
            })?
            .collect::<Result<_, _>>()?;
        Ok((events, reactions))
    }

    /// Whether the room is kept from the previous address and can only be read.
    pub fn is_archived(&self, room_id: &str) -> bool {
        self.db()
            .query_row(
                "SELECT archived FROM rooms WHERE room_id = ?1",
                [room_id],
                |r| r.get(0),
            )
            .unwrap_or(false)
    }
}

#[cfg(test)]
mod tests {
    use koksha_proto::room::RoomEvent;
    use serde_json::json;

    use super::*;

    fn room(id: &str, kind: &str) -> RoomSummary {
        serde_json::from_value(json!({
            "room_id": id, "kind": kind, "peer": "boris@a.test", "my_role": "member",
            "member_count": 2, "read_seq": 0, "unread": 3
        }))
        .expect("room")
    }

    fn event(room: &str, seq: i64, sender: &str) -> RoomEvent {
        serde_json::from_value(json!({
            "room_id": room, "event_id": format!("e{room}{seq}"), "seq": seq, "sender": sender,
            "type": "message", "origin_ts": seq, "content": {}
        }))
        .expect("event")
    }

    #[test]
    fn history_survives_a_move() {
        let old = Store::in_memory([1; 32]).expect("old");
        let new = Store::in_memory([2; 32]).expect("new");
        old.put_room(&room("r1", "dm")).expect("room");
        old.put_room(&room("s1", "space")).expect("space");
        let body = json!({ "type": "message", "content": { "body": "hi" } });
        for (seq, who) in [(1, "anna@a.test"), (2, "boris@a.test")] {
            old.insert_event(&event("r1", seq, who), Some(&body), None)
                .expect("event");
        }
        old.add_reaction("x1", "r1", "er12", "anna@a.test", "👍")
            .expect("reaction");

        let ids = new
            .import_archive(&old, "anna@a.test", "anna@b.test")
            .expect("import");
        assert_eq!(ids, ["r1"]);
        assert!(new.is_archived("r1"));
        let rows = new.timeline("r1", None, 50).expect("timeline");
        assert_eq!(rows.len(), 2);
        assert_eq!(rows[0].sender, "anna@b.test");
        assert_eq!(rows[1].sender, "boris@a.test");
        assert_eq!(rows[1].body.as_ref(), Some(&body));
        assert_eq!(rows[1].reactions.len(), 1);
        // The reaction came without its event: the time is not known.
        assert_eq!(
            new.reactors("er12").expect("reactors"),
            [("anna@b.test".to_owned(), "👍".to_owned(), None)]
        );
        // One with its event has the time of it; the newest is the first.
        new.add_reaction("er11", "r1", "er12", "boris@a.test", "🔥")
            .expect("reaction");
        let all = new.reactors("er12").expect("reactors");
        assert_eq!(all.len(), 2);
        assert_eq!(all[0].0, "boris@a.test");
        assert!(all[0].2.is_some());

        // The room list of the new server does not remove the archive...
        new.replace_rooms(&[]).expect("replace");
        assert!(new.is_archived("r1"));
        // ...and a group that has moved along is an ordinary room again.
        new.replace_rooms(&[room("r1", "group")]).expect("replace");
        assert!(!new.is_archived("r1"));
        assert_eq!(new.timeline("r1", None, 50).expect("timeline").len(), 2);
    }
}
