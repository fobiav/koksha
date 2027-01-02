//! Room events and unsent messages.
//!
//! `raw` is the event as the server sent it (message content there is already encrypted). `body` is
//! the decrypted `{type, content}` sealed with the device key; `NULL` while there is no key of the
//! Megolm session `session_id`.

use koksha_proto::room::RoomEvent;
use rusqlite::{OptionalExtension, Row, params};

use super::Store;
use crate::client::types::MessageQuery;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// An event waiting for decryption.
pub struct StoredEvent {
    pub event: RoomEvent,
}

/// A timeline line for display.
#[derive(Debug, Clone)]
pub struct TimelineRow {
    pub event_id: String,
    pub seq: i64,
    pub sender: String,
    pub kind: String,
    pub origin_ts: i64,
    pub raw: RoomEvent,
    /// Decrypted `{type, content}` (or open content).
    pub body: Option<serde_json::Value>,
    pub redacted: bool,
    pub edited: bool,
    /// Reactions: (emoji, who).
    pub reactions: Vec<(String, String)>,
}

/// A message being searched.
pub struct SearchRow {
    pub event_id: String,
    pub seq: i64,
    pub body: serde_json::Value,
}

/// An unsent message.
#[derive(Debug, Clone)]
pub struct PendingRow {
    pub txn_id: String,
    pub room_id: String,
    pub body: serde_json::Value,
    pub created_at: i64,
    pub failed: bool,
}

/// Event types seen in the timeline.
const VISIBLE: &str = "('message','member','room.name','room.avatar','call.log')";

/// Whether an event is seen in the timeline and the chat list; joining and leaving only where there
/// are many members (`members`).
pub fn visible(kind: &str, members: bool) -> bool {
    match kind {
        "member" => members,
        _ => VISIBLE.contains(&format!("'{kind}'")),
    }
}

/// In a chat: not deleted, neither for everyone nor for me, and not a report to me.
const PRESENT: &str = "redacted = 0 AND event_id NOT IN (SELECT event_id FROM dismissed)
    AND event_id NOT IN (SELECT event_id FROM reports)";

/// Columns of [`RawRow`].
const ROW_COLUMNS: &str = "event_id, seq, sender, kind, origin_ts, raw, body, redacted, edited";

pub(super) fn json_err(e: serde_json::Error) -> CoreError {
    CoreError::new(CoreErrorKind::Storage, e.to_string())
}

impl Store {
    fn open_json(&self, sealed: &[u8]) -> CoreResult<serde_json::Value> {
        serde_json::from_slice(&self.open_sealed(sealed)?).map_err(json_err)
    }

    /// Saves an event. `false` if it was already there.
    pub fn insert_event(
        &self,
        ev: &RoomEvent,
        body: Option<&serde_json::Value>,
        session_id: Option<&str>,
    ) -> CoreResult<bool> {
        let raw = serde_json::to_string(ev).map_err(json_err)?;
        let sealed = body
            .map(|b| serde_json::to_vec(b).map(|v| self.seal(&v)))
            .transpose()
            .map_err(json_err)?;
        let n = self.db().execute(
            "INSERT OR IGNORE INTO events
                (room_id, seq, event_id, sender, kind, origin_ts, raw, body, redacted, session_id)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)",
            params![
                ev.room_id,
                ev.seq,
                ev.event_id,
                ev.sender,
                ev.kind,
                ev.origin_ts,
                raw,
                sealed,
                ev.redacted,
                session_id
            ],
        )?;
        Ok(n > 0)
    }

    pub fn has_event(&self, event_id: &str) -> CoreResult<bool> {
        Ok(self
            .db()
            .query_row(
                "SELECT 1 FROM events WHERE event_id = ?1",
                [event_id],
                |_| Ok(()),
            )
            .optional()?
            .is_some())
    }

    pub fn set_body(&self, event_id: &str, body: &serde_json::Value) -> CoreResult<()> {
        let sealed = self.seal(&serde_json::to_vec(body).map_err(json_err)?);
        self.db().execute(
            "UPDATE events SET body = ?2 WHERE event_id = ?1",
            params![event_id, sealed],
        )?;
        Ok(())
    }

    /// Decrypted content of an event (for replies and edits).
    pub fn event_body(&self, event_id: &str) -> CoreResult<Option<(String, serde_json::Value)>> {
        let row: Option<(String, Option<Vec<u8>>)> = self
            .db()
            .query_row(
                "SELECT sender, body FROM events WHERE event_id = ?1",
                [event_id],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .optional()?;
        match row {
            Some((sender, Some(b))) => Ok(Some((sender, self.open_json(&b)?))),
            _ => Ok(None),
        }
    }

    /// The event is here and nobody deleted it, neither for everyone nor for this account.
    pub fn is_present(&self, event_id: &str) -> CoreResult<bool> {
        Ok(self.db().query_row(
            &format!("SELECT EXISTS(SELECT 1 FROM events WHERE event_id = ?1 AND {PRESENT})"),
            [event_id],
            |r| r.get(0),
        )?)
    }

    /// Own messages with content: `(room_id, body)` (for the list of own files).
    pub fn own_bodies(&self, sender: &str) -> CoreResult<Vec<(String, serde_json::Value)>> {
        let rows: Vec<(String, Vec<u8>)> = {
            let db = self.db();
            let mut stmt = db.prepare(
                "SELECT room_id, body FROM events
                 WHERE sender = ?1 AND body IS NOT NULL AND redacted = 0",
            )?;
            stmt.query_map([sender], |r| Ok((r.get(0)?, r.get(1)?)))?
                .collect::<Result<_, _>>()?
        };
        rows.into_iter()
            .map(|(room, b)| Ok((room, self.open_json(&b)?)))
            .collect()
    }

    /// Author, time and decrypted content (for forwarding).
    pub fn event_for_forward(
        &self,
        event_id: &str,
    ) -> CoreResult<Option<(String, i64, serde_json::Value)>> {
        let row: Option<(String, i64, Option<Vec<u8>>)> = self
            .db()
            .query_row(
                &format!(
                    "SELECT sender, origin_ts, body FROM events WHERE event_id = ?1 AND {PRESENT}"
                ),
                [event_id],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
            )
            .optional()?;
        match row {
            Some((sender, ts, Some(b))) => Ok(Some((sender, ts, self.open_json(&b)?))),
            _ => Ok(None),
        }
    }

    /// An edit: new content of the target, an "edited" mark.
    pub fn apply_edit(&self, target: &str, body: &serde_json::Value) -> CoreResult<()> {
        let sealed = self.seal(&serde_json::to_vec(body).map_err(json_err)?);
        self.db().execute(
            "UPDATE events SET body = ?2, edited = 1 WHERE event_id = ?1 AND redacted = 0",
            params![target, sealed],
        )?;
        Ok(())
    }

    /// A deletion: content is erased, a reaction is removed.
    pub fn apply_redact(&self, target: &str) -> CoreResult<()> {
        let db = self.db();
        db.execute(
            "UPDATE events SET redacted = 1, body = NULL WHERE event_id = ?1",
            [target],
        )?;
        db.execute("DELETE FROM reactions WHERE event_id = ?1", [target])?;
        Ok(())
    }

    /// Erase everything a person wrote (their account is deleted). Returns the erased messages with
    /// their rooms.
    pub fn erase_sender(&self, sender: &str) -> CoreResult<Vec<(String, String)>> {
        let mut db = self.db();
        let tx = db.transaction()?;
        let erased = tx
            .prepare(
                "SELECT room_id, event_id FROM events
                 WHERE sender = ?1 AND redacted = 0 AND kind = 'message'",
            )?
            .query_map([sender], |r| Ok((r.get(0)?, r.get(1)?)))?
            .collect::<Result<Vec<_>, _>>()?;
        tx.execute(
            "UPDATE events SET redacted = 1, body = NULL
             WHERE sender = ?1 AND kind IN ('message', 'edit', 'reaction')",
            [sender],
        )?;
        tx.execute("DELETE FROM reactions WHERE sender = ?1", [sender])?;
        tx.commit()?;
        drop(db);
        self.erase_last_of(sender)?;
        Ok(erased)
    }

    /// Hide messages for me only. Returns the new ones with their rooms (a message this device has
    /// not received yet has none).
    pub fn dismiss(&self, event_ids: &[String]) -> CoreResult<Vec<(String, String)>> {
        let mut db = self.db();
        let tx = db.transaction()?;
        let mut fresh = Vec::new();
        for id in event_ids {
            if tx.execute(
                "INSERT OR IGNORE INTO dismissed (event_id) VALUES (?1)",
                [id],
            )? == 0
            {
                continue;
            }
            let room: Option<String> = tx
                .query_row(
                    "SELECT room_id FROM events WHERE event_id = ?1",
                    [id],
                    |r| r.get(0),
                )
                .optional()?;
            fresh.extend(room.map(|r| (r, id.clone())));
        }
        tx.commit()?;
        Ok(fresh)
    }

    pub fn is_dismissed(&self, event_id: &str) -> CoreResult<bool> {
        Ok(self.db().query_row(
            "SELECT EXISTS (SELECT 1 FROM dismissed WHERE event_id = ?1)",
            [event_id],
            |r| r.get(0),
        )?)
    }

    /// The latest `limit` messages hidden for me, in the order of deletion.
    pub fn dismissed(&self, limit: u32) -> CoreResult<Vec<String>> {
        let db = self.db();
        let mut st = db.prepare("SELECT event_id FROM dismissed ORDER BY n DESC LIMIT ?1")?;
        let mut ids: Vec<String> = st
            .query_map([limit], |r| r.get(0))?
            .collect::<Result<_, _>>()?;
        ids.reverse();
        Ok(ids)
    }

    pub fn add_reaction(
        &self,
        event_id: &str,
        room_id: &str,
        target: &str,
        sender: &str,
        key: &str,
    ) -> CoreResult<()> {
        self.db().execute(
            "INSERT OR IGNORE INTO reactions (event_id, room_id, target, sender, key)
             VALUES (?1, ?2, ?3, ?4, ?5)",
            params![event_id, room_id, target, sender, key],
        )?;
        Ok(())
    }

    /// The own reaction to an event with this emoji (to remove it by pressing again).
    pub fn own_reaction(
        &self,
        target: &str,
        sender: &str,
        key: &str,
    ) -> CoreResult<Option<String>> {
        Ok(self
            .db()
            .query_row(
                "SELECT event_id FROM reactions WHERE target = ?1 AND sender = ?2 AND key = ?3",
                params![target, sender, key],
                |r| r.get(0),
            )
            .optional()?)
    }

    /// Events waiting for a session key.
    pub fn waiting_for(&self, session_id: &str) -> CoreResult<Vec<StoredEvent>> {
        let db = self.db();
        let mut st = db.prepare(
            "SELECT raw FROM events WHERE session_id = ?1 AND body IS NULL AND redacted = 0",
        )?;
        let raws: Vec<String> = st
            .query_map([session_id], |r| r.get(0))?
            .collect::<Result<_, _>>()?;
        raws.iter()
            .map(|r| {
                serde_json::from_str(r)
                    .map(|event| StoredEvent { event })
                    .map_err(json_err)
            })
            .collect()
    }

    /// Undecrypted events sent after `since`, the newest first.
    pub fn waiting_since(&self, since: i64) -> CoreResult<Vec<RoomEvent>> {
        self.raw_events(
            "SELECT raw FROM events WHERE session_id IS NOT NULL AND body IS NULL AND redacted = 0
             AND origin_ts > ?1 ORDER BY origin_ts DESC LIMIT 500",
            params![since],
        )
    }

    /// Undecrypted messages of a room, the newest first.
    pub fn waiting_in(&self, room_id: &str) -> CoreResult<Vec<RoomEvent>> {
        self.raw_events(
            "SELECT raw FROM events WHERE room_id = ?1 AND session_id IS NOT NULL AND body IS NULL
             AND redacted = 0 ORDER BY seq DESC LIMIT 2000",
            params![room_id],
        )
    }

    /// Where a message is: the room, its number, whether it is decrypted.
    pub fn event_place(&self, event_id: &str) -> CoreResult<Option<(String, i64, bool)>> {
        Ok(self
            .db()
            .query_row(
                "SELECT room_id, seq, body IS NOT NULL FROM events WHERE event_id = ?1",
                [event_id],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
            )
            .optional()?)
    }

    /// Whether the message is known here as deleted, for everyone or for this account.
    pub fn is_deleted(&self, event_id: &str) -> CoreResult<bool> {
        Ok(self.db().query_row(
            &format!("SELECT EXISTS(SELECT 1 FROM events WHERE event_id = ?1 AND NOT ({PRESENT}))"),
            [event_id],
            |r| r.get(0),
        )?)
    }

    pub fn event(&self, event_id: &str) -> CoreResult<Option<RoomEvent>> {
        let found = self.raw_events(
            "SELECT raw FROM events WHERE event_id = ?1 AND redacted = 0",
            params![event_id],
        )?;
        Ok(found.into_iter().next())
    }

    /// Saved changes of the members of a room, in order.
    pub fn member_events(&self, room_id: &str) -> CoreResult<Vec<RoomEvent>> {
        self.raw_events(
            "SELECT raw FROM events WHERE room_id = ?1 AND kind = ?2 ORDER BY seq",
            params![room_id, koksha_proto::room::event_type::MEMBER],
        )
    }

    fn raw_events(&self, sql: &str, args: &[&dyn rusqlite::ToSql]) -> CoreResult<Vec<RoomEvent>> {
        let db = self.db();
        let mut st = db.prepare(sql)?;
        let raws: Vec<String> = st
            .query_map(args, |r| r.get(0))?
            .collect::<Result<_, _>>()?;
        raws.iter()
            .map(|r| serde_json::from_str(r).map_err(json_err))
            .collect()
    }

    /// The smallest and largest saved `seq` of a room.
    pub fn seq_range(&self, room_id: &str) -> CoreResult<Option<(i64, i64)>> {
        let r: (Option<i64>, Option<i64>) = self.db().query_row(
            "SELECT min(seq), max(seq) FROM events WHERE room_id = ?1",
            [room_id],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;
        Ok(r.0.zip(r.1))
    }

    /// Visible events up to `before` (exclusive), by ascending `seq`. Deleted ones leave no trace.
    pub fn timeline(
        &self,
        room_id: &str,
        before: Option<i64>,
        limit: u32,
    ) -> CoreResult<Vec<TimelineRow>> {
        let sql = format!(
            "SELECT {ROW_COLUMNS} FROM events
             WHERE room_id = ?1 AND seq < ?2 AND kind IN {VISIBLE} AND {PRESENT}
             ORDER BY seq DESC LIMIT ?3"
        );
        let raw_rows: Vec<RawRow> = {
            let db = self.db();
            let mut st = db.prepare(&sql)?;
            st.query_map(
                params![room_id, before.unwrap_or(i64::MAX), limit],
                RawRow::from,
            )?
            .collect::<Result<_, _>>()?
        };
        raw_rows
            .into_iter()
            .rev()
            .map(|r| self.timeline_row(r))
            .collect()
    }

    /// The message calls me: by name or with everybody.
    pub fn add_mention(
        &self,
        event_id: &str,
        room_id: &str,
        seq: i64,
        by_name: bool,
    ) -> CoreResult<()> {
        self.db().execute(
            "INSERT OR IGNORE INTO mentions (event_id, room_id, seq, by_name)
             VALUES (?1, ?2, ?3, ?4)",
            params![event_id, room_id, seq, by_name],
        )?;
        Ok(())
    }

    /// Whether the message calls me, and whether by name.
    pub fn mention(&self, event_id: &str) -> CoreResult<Option<bool>> {
        Ok(self
            .db()
            .query_row(
                "SELECT by_name FROM mentions WHERE event_id = ?1",
                [event_id],
                |r| r.get(0),
            )
            .optional()?)
    }

    /// Whether a message above `seq` calls me.
    pub fn mentioned_after(&self, room_id: &str, seq: i64) -> CoreResult<bool> {
        Ok(self.db().query_row(
            &format!(
                "SELECT EXISTS (SELECT 1 FROM events WHERE {PRESENT} AND event_id IN
                 (SELECT event_id FROM mentions WHERE room_id = ?1 AND seq > ?2))"
            ),
            params![room_id, seq],
            |r| r.get(0),
        )?)
    }

    /// The message is a report to me: from now on it is only in the list of reports.
    pub fn add_report(&self, event_id: &str) -> CoreResult<()> {
        self.db().execute(
            "INSERT OR IGNORE INTO reports (event_id) VALUES (?1)",
            [event_id],
        )?;
        Ok(())
    }

    pub fn is_report(&self, event_id: &str) -> CoreResult<bool> {
        Ok(self.db().query_row(
            "SELECT EXISTS (SELECT 1 FROM reports WHERE event_id = ?1)",
            [event_id],
            |r| r.get(0),
        )?)
    }

    /// Reports in a room above `seq`: the server counts them as unread messages.
    pub fn reports_after(&self, room_id: &str, seq: i64) -> CoreResult<u32> {
        Ok(self.db().query_row(
            "SELECT COUNT(*) FROM events
             WHERE room_id = ?1 AND seq > ?2 AND event_id IN (SELECT event_id FROM reports)",
            params![room_id, seq],
            |r| r.get(0),
        )?)
    }

    /// Reports to me that are not deleted, with their content.
    pub fn reports(&self) -> CoreResult<Vec<(RoomEvent, serde_json::Value)>> {
        let rows: Vec<(String, Vec<u8>)> = {
            let db = self.db();
            let mut st = db.prepare(
                "SELECT raw, body FROM events
                 WHERE event_id IN (SELECT event_id FROM reports) AND redacted = 0
                   AND body IS NOT NULL
                   AND event_id NOT IN (SELECT event_id FROM dismissed)
                 ORDER BY origin_ts DESC",
            )?;
            st.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?
                .collect::<Result<_, _>>()?
        };
        rows.into_iter()
            .map(|(raw, body)| {
                Ok((
                    serde_json::from_str(&raw).map_err(json_err)?,
                    self.open_json(&body)?,
                ))
            })
            .collect()
    }

    /// Decrypted messages below `before` that suit the author and the time of `query`, the newest
    /// first. The text is compared by the caller.
    pub fn messages_before(
        &self,
        room_id: &str,
        before: i64,
        query: &MessageQuery,
        limit: u32,
    ) -> CoreResult<Vec<SearchRow>> {
        let rows: Vec<(String, i64, Vec<u8>)> = {
            let db = self.db();
            let mut st = db.prepare(&format!(
                "SELECT event_id, seq, body FROM events
                 WHERE room_id = ?1 AND seq < ?2 AND kind = ?3 AND body IS NOT NULL AND {PRESENT}
                   AND (?4 IS NULL OR sender = ?4)
                   AND (?5 IS NULL OR origin_ts >= ?5) AND (?6 IS NULL OR origin_ts < ?6)
                 ORDER BY seq DESC LIMIT ?7"
            ))?;
            st.query_map(
                params![
                    room_id,
                    before,
                    koksha_proto::room::event_type::MESSAGE,
                    query.sender,
                    query.from,
                    query.until,
                    limit
                ],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
            )?
            .collect::<Result<_, _>>()?
        };
        rows.into_iter()
            .map(|(event_id, seq, body)| {
                Ok(SearchRow {
                    event_id,
                    seq,
                    body: self.open_json(&body)?,
                })
            })
            .collect()
    }

    /// The same in all chats: messages earlier than `before`, with their room and time.
    pub fn messages_everywhere(
        &self,
        before: i64,
        query: &MessageQuery,
        limit: u32,
    ) -> CoreResult<Vec<(String, i64, SearchRow)>> {
        let rows: Vec<(String, i64, String, i64, Vec<u8>)> = {
            let db = self.db();
            let mut st = db.prepare(&format!(
                "SELECT room_id, origin_ts, event_id, seq, body FROM events
                 WHERE origin_ts < ?1 AND kind = 'message' AND body IS NOT NULL AND {PRESENT}
                   AND (?2 IS NULL OR sender = ?2) AND (?3 IS NULL OR origin_ts >= ?3)
                   AND room_id IN (SELECT room_id FROM rooms)
                   AND (?5 IS NULL OR room_id IN (SELECT value FROM json_each(?5)))
                 ORDER BY origin_ts DESC, seq DESC LIMIT ?4"
            ))?;
            let rooms = query
                .rooms
                .as_ref()
                .map(|r| serde_json::json!(r).to_string());
            st.query_map(
                params![before, query.sender, query.from, limit, rooms],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?, r.get(3)?, r.get(4)?)),
            )?
            .collect::<Result<_, _>>()?
        };
        rows.into_iter()
            .map(|(room_id, ts, event_id, seq, body)| {
                let body = self.open_json(&body)?;
                Ok((
                    room_id,
                    ts,
                    SearchRow {
                        event_id,
                        seq,
                        body,
                    },
                ))
            })
            .collect()
    }

    /// `seq` and time of the oldest saved event of a room.
    pub fn oldest_event(&self, room_id: &str) -> CoreResult<Option<(i64, i64)>> {
        Ok(self
            .db()
            .query_row(
                "SELECT seq, origin_ts FROM events WHERE room_id = ?1 ORDER BY seq LIMIT 1",
                [room_id],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .optional()?)
    }

    /// One event, if it is on the device.
    pub fn event_row(&self, event_id: &str) -> CoreResult<Option<TimelineRow>> {
        let row = self
            .db()
            .query_row(
                &format!("SELECT {ROW_COLUMNS} FROM events WHERE event_id = ?1"),
                [event_id],
                RawRow::from,
            )
            .optional()?;
        row.map(|r| self.timeline_row(r)).transpose()
    }

    /// The last visible event of a room (`members`: see [`visible`]).
    pub fn last_visible(&self, room_id: &str, members: bool) -> CoreResult<Option<TimelineRow>> {
        let row = self
            .db()
            .query_row(
                &format!(
                    "SELECT {ROW_COLUMNS} FROM events
                     WHERE room_id = ?1 AND kind IN {VISIBLE} AND {PRESENT}
                       AND (?2 OR kind <> 'member')
                     ORDER BY seq DESC LIMIT 1"
                ),
                params![room_id, members],
                RawRow::from,
            )
            .optional()?;
        row.map(|r| self.timeline_row(r)).transpose()
    }

    fn timeline_row(&self, r: RawRow) -> CoreResult<TimelineRow> {
        let body = r.body.as_deref().map(|b| self.open_json(b)).transpose()?;
        let reactions = self.reactions(&r.event_id)?;
        Ok(TimelineRow {
            raw: serde_json::from_str(&r.raw).map_err(json_err)?,
            event_id: r.event_id,
            seq: r.seq,
            sender: r.sender,
            kind: r.kind,
            origin_ts: r.origin_ts,
            body,
            redacted: r.redacted,
            edited: r.edited,
            reactions,
        })
    }

    /// Who reacted to an event and when, the newest first: sender, emoji, time.
    pub fn reactors(&self, target: &str) -> CoreResult<Vec<(String, String, Option<i64>)>> {
        let db = self.db();
        // A reaction of a kept chat may be without its event.
        let mut st = db.prepare(
            "SELECT r.sender, r.key, e.origin_ts FROM reactions r
             LEFT JOIN events e ON e.event_id = r.event_id
             WHERE r.target = ?1 ORDER BY e.origin_ts DESC, r.rowid DESC",
        )?;
        let rows = st
            .query_map([target], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?
            .collect::<Result<_, _>>()?;
        Ok(rows)
    }

    fn reactions(&self, target: &str) -> CoreResult<Vec<(String, String)>> {
        let db = self.db();
        let mut st =
            db.prepare("SELECT key, sender FROM reactions WHERE target = ?1 ORDER BY rowid")?;
        let rows = st
            .query_map([target], |r| Ok((r.get(0)?, r.get(1)?)))?
            .collect::<Result<_, _>>()?;
        Ok(rows)
    }

    // --- unsent ---------------------------------------------------------

    pub fn add_pending(
        &self,
        txn_id: &str,
        room_id: &str,
        body: &serde_json::Value,
        now: i64,
    ) -> CoreResult<()> {
        let sealed = self.seal(&serde_json::to_vec(body).map_err(json_err)?);
        self.db().execute(
            "INSERT OR REPLACE INTO pending (txn_id, room_id, body, created_at, failed)
             VALUES (?1, ?2, ?3, ?4, 0)",
            params![txn_id, room_id, sealed, now],
        )?;
        Ok(())
    }

    pub fn set_pending_failed(&self, txn_id: &str, failed: bool) -> CoreResult<()> {
        self.db().execute(
            "UPDATE pending SET failed = ?2 WHERE txn_id = ?1",
            params![txn_id, failed],
        )?;
        Ok(())
    }

    pub fn remove_pending(&self, txn_id: &str) -> CoreResult<()> {
        self.db()
            .execute("DELETE FROM pending WHERE txn_id = ?1", [txn_id])?;
        Ok(())
    }

    /// Unsent ones of one room or all (`None`), by time.
    pub fn pending(&self, room_id: Option<&str>) -> CoreResult<Vec<PendingRow>> {
        let rows: Vec<(String, String, Vec<u8>, i64, bool)> = {
            let db = self.db();
            let mut st = db.prepare(
                "SELECT txn_id, room_id, body, created_at, failed FROM pending
                 WHERE ?1 IS NULL OR room_id = ?1 ORDER BY created_at, rowid",
            )?;
            st.query_map([room_id], |r| {
                Ok((r.get(0)?, r.get(1)?, r.get(2)?, r.get(3)?, r.get(4)?))
            })?
            .collect::<Result<_, _>>()?
        };
        rows.into_iter()
            .map(|(txn_id, room_id, b, created_at, failed)| {
                Ok(PendingRow {
                    txn_id,
                    room_id,
                    body: self.open_json(&b)?,
                    created_at,
                    failed,
                })
            })
            .collect()
    }
}

struct RawRow {
    event_id: String,
    seq: i64,
    sender: String,
    kind: String,
    origin_ts: i64,
    raw: String,
    body: Option<Vec<u8>>,
    redacted: bool,
    edited: bool,
}

impl RawRow {
    fn from(r: &Row<'_>) -> rusqlite::Result<Self> {
        Ok(Self {
            event_id: r.get(0)?,
            seq: r.get(1)?,
            sender: r.get(2)?,
            kind: r.get(3)?,
            origin_ts: r.get(4)?,
            raw: r.get(5)?,
            body: r.get(6)?,
            redacted: r.get(7)?,
            edited: r.get(8)?,
        })
    }
}
