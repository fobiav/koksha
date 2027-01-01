//! Encryption state: the Olm account, Olm and Megolm sessions, keys of other people's devices.
//! vodozemac pickles are encrypted with the device key.

use rusqlite::{OptionalExtension, params};

use super::{Store, now_ms};
use crate::error::CoreResult;

const ACCOUNT: &str = "olm.account";

/// Keys of another person's device (checked against their profile).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeviceRow {
    pub user: String,
    pub device_id: String,
    pub curve25519: String,
    pub ed25519: String,
}

/// An incoming Megolm session.
pub struct InboundRow {
    pub session_id: String,
    pub room_id: String,
    pub sender: String,
    pub sender_device: String,
    pub pickle: String,
}

/// The outgoing Megolm session of a room.
pub struct OutboundRow {
    pub pickle: String,
    pub created_at: i64,
    pub messages: i64,
    /// Who already has the key: `address|device`.
    pub shared: Vec<String>,
}

impl Store {
    pub fn olm_account(&self) -> CoreResult<Option<String>> {
        Ok(self
            .kv_get(ACCOUNT)?
            .and_then(|v| String::from_utf8(v).ok()))
    }

    pub fn save_olm_account(&self, pickle: &str) -> CoreResult<()> {
        self.kv_set(ACCOUNT, pickle.as_bytes())
    }

    /// Olm sessions with a device, recent first.
    pub fn olm_sessions(&self, sender_key: &str) -> CoreResult<Vec<(String, String)>> {
        let db = self.db();
        let mut st = db.prepare(
            "SELECT session_id, pickle FROM olm_sessions WHERE sender_key = ?1
             ORDER BY last_used DESC",
        )?;
        let rows = st
            .query_map([sender_key], |r| Ok((r.get(0)?, r.get(1)?)))?
            .collect::<Result<_, _>>()?;
        Ok(rows)
    }

    pub fn save_olm_session(
        &self,
        session_id: &str,
        sender_key: &str,
        pickle: &str,
    ) -> CoreResult<()> {
        self.db().execute(
            "INSERT INTO olm_sessions (session_id, sender_key, pickle, last_used)
             VALUES (?1, ?2, ?3, ?4)
             ON CONFLICT(session_id) DO UPDATE SET pickle = excluded.pickle,
                 last_used = excluded.last_used",
            params![session_id, sender_key, pickle, now_ms()],
        )?;
        Ok(())
    }

    pub fn inbound_session(&self, session_id: &str) -> CoreResult<Option<InboundRow>> {
        Ok(self
            .db()
            .query_row(
                "SELECT session_id, room_id, sender, sender_device, pickle
                 FROM inbound_sessions WHERE session_id = ?1",
                [session_id],
                |r| {
                    Ok(InboundRow {
                        session_id: r.get(0)?,
                        room_id: r.get(1)?,
                        sender: r.get(2)?,
                        sender_device: r.get(3)?,
                        pickle: r.get(4)?,
                    })
                },
            )
            .optional()?)
    }

    /// Saves an incoming session. `backed_up`: already in the backup on the server.
    pub fn save_inbound_session(&self, s: &InboundRow, backed_up: bool) -> CoreResult<()> {
        self.db().execute(
            "INSERT INTO inbound_sessions (session_id, room_id, sender, sender_device, pickle, backed_up)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6)
             ON CONFLICT(session_id) DO UPDATE SET pickle = excluded.pickle, backed_up = excluded.backed_up",
            params![s.session_id, s.room_id, s.sender, s.sender_device, s.pickle, backed_up],
        )?;
        Ok(())
    }

    pub fn all_inbound_sessions(&self) -> CoreResult<Vec<InboundRow>> {
        let db = self.db();
        let mut st = db.prepare(
            "SELECT session_id, room_id, sender, sender_device, pickle FROM inbound_sessions",
        )?;
        let rows = st
            .query_map([], |r| {
                Ok(InboundRow {
                    session_id: r.get(0)?,
                    room_id: r.get(1)?,
                    sender: r.get(2)?,
                    sender_device: r.get(3)?,
                    pickle: r.get(4)?,
                })
            })?
            .collect::<Result<_, _>>()?;
        Ok(rows)
    }

    pub fn has_unbacked_sessions(&self) -> CoreResult<bool> {
        Ok(self
            .db()
            .query_row(
                "SELECT 1 FROM inbound_sessions WHERE backed_up = 0 LIMIT 1",
                [],
                |_| Ok(()),
            )
            .optional()?
            .is_some())
    }

    pub fn mark_all_backed_up(&self) -> CoreResult<()> {
        self.db()
            .execute("UPDATE inbound_sessions SET backed_up = 1", [])?;
        Ok(())
    }

    pub fn mark_none_backed_up(&self) -> CoreResult<()> {
        self.db()
            .execute("UPDATE inbound_sessions SET backed_up = 0", [])?;
        Ok(())
    }

    pub fn outbound_session(&self, room_id: &str) -> CoreResult<Option<OutboundRow>> {
        let row: Option<(String, i64, i64, String)> = self
            .db()
            .query_row(
                "SELECT pickle, created_at, messages, shared FROM outbound_sessions WHERE room_id = ?1",
                [room_id],
                |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?, r.get(3)?)),
            )
            .optional()?;
        Ok(
            row.map(|(pickle, created_at, messages, shared)| OutboundRow {
                pickle,
                created_at,
                messages,
                shared: serde_json::from_str(&shared).unwrap_or_default(),
            }),
        )
    }

    pub fn save_outbound_session(&self, room_id: &str, s: &OutboundRow) -> CoreResult<()> {
        let shared = serde_json::to_string(&s.shared).unwrap_or_else(|_| "[]".into());
        self.db().execute(
            "INSERT OR REPLACE INTO outbound_sessions (room_id, pickle, created_at, messages, shared)
             VALUES (?1, ?2, ?3, ?4, ?5)",
            params![room_id, s.pickle, s.created_at, s.messages, shared],
        )?;
        Ok(())
    }

    /// Reset the outgoing session (the room members changed).
    pub fn drop_outbound_session(&self, room_id: &str) -> CoreResult<()> {
        self.db().execute(
            "DELETE FROM outbound_sessions WHERE room_id = ?1",
            [room_id],
        )?;
        Ok(())
    }

    pub fn devices(&self, user: &str) -> CoreResult<Vec<DeviceRow>> {
        let db = self.db();
        let mut st = db.prepare(
            "SELECT user, device_id, curve25519, ed25519 FROM devices WHERE user = ?1 ORDER BY device_id",
        )?;
        let rows = st
            .query_map([user], |r| {
                Ok(DeviceRow {
                    user: r.get(0)?,
                    device_id: r.get(1)?,
                    curve25519: r.get(2)?,
                    ed25519: r.get(3)?,
                })
            })?
            .collect::<Result<_, _>>()?;
        Ok(rows)
    }

    /// A device by its Curve25519 key (the sender of an Olm message).
    pub fn device_by_curve(&self, user: &str, curve: &str) -> CoreResult<Option<DeviceRow>> {
        Ok(self
            .devices(user)?
            .into_iter()
            .find(|d| d.curve25519 == curve))
    }

    /// Replaces a user's list of devices.
    pub fn replace_devices(&self, user: &str, devices: &[DeviceRow]) -> CoreResult<()> {
        let mut db = self.db();
        let tx = db.transaction()?;
        tx.execute("DELETE FROM devices WHERE user = ?1", [user])?;
        for d in devices {
            tx.execute(
                "INSERT INTO devices (user, device_id, curve25519, ed25519) VALUES (?1, ?2, ?3, ?4)",
                params![d.user, d.device_id, d.curve25519, d.ed25519],
            )?;
        }
        tx.commit()?;
        Ok(())
    }

    /// The identity key seen for a user the first time (trust on first use).
    pub fn known_identity(&self, user: &str) -> CoreResult<Option<String>> {
        Ok(self
            .db()
            .query_row(
                "SELECT identity_key FROM identities WHERE user = ?1",
                [user],
                |r| r.get(0),
            )
            .optional()?)
    }

    pub fn remember_identity(&self, user: &str, key: &str) -> CoreResult<()> {
        self.db().execute(
            "INSERT OR IGNORE INTO identities (user, identity_key) VALUES (?1, ?2)",
            params![user, key],
        )?;
        Ok(())
    }
}
