//! The local account database on the device (SQLite): the only place where the core keeps data
//! between runs.
//!
//! Secrets (Olm/Megolm keys, decrypted messages) lie in the database encrypted with the device key
//! (`local_key`); the key itself is kept in protected system storage together with the session.
//! Only metadata the server sees anyway is open: room ids, order, time.

mod archive;
mod crypto_store;
mod events;
mod p2p;
mod rooms;

use std::path::Path;
use std::sync::{Mutex, MutexGuard};

use rusqlite::{Connection, OptionalExtension, params};

pub use crypto_store::{DeviceRow, InboundRow, OutboundRow};
pub use events::{PendingRow, StoredEvent, TimelineRow, visible};

use crate::crypto::aead;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Migrations in order; version number = index + 1. Only add to the end.
const MIGRATIONS: &[&str] = &[
    r#"
CREATE TABLE kv (key TEXT PRIMARY KEY, value BLOB NOT NULL);
CREATE TABLE rooms (
    room_id TEXT PRIMARY KEY,
    summary TEXT NOT NULL,
    members TEXT,
    last_ts INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE events (
    room_id TEXT NOT NULL,
    seq INTEGER NOT NULL,
    event_id TEXT NOT NULL UNIQUE,
    sender TEXT NOT NULL,
    kind TEXT NOT NULL,
    origin_ts INTEGER NOT NULL,
    raw TEXT NOT NULL,
    body BLOB,
    redacted INTEGER NOT NULL DEFAULT 0,
    edited INTEGER NOT NULL DEFAULT 0,
    session_id TEXT,
    PRIMARY KEY (room_id, seq)
);
CREATE INDEX events_waiting ON events(session_id) WHERE body IS NULL;
CREATE TABLE reactions (
    event_id TEXT PRIMARY KEY,
    room_id TEXT NOT NULL,
    target TEXT NOT NULL,
    sender TEXT NOT NULL,
    key TEXT NOT NULL
);
CREATE INDEX reactions_target ON reactions(target);
CREATE TABLE pending (
    txn_id TEXT PRIMARY KEY,
    room_id TEXT NOT NULL,
    body BLOB NOT NULL,
    created_at INTEGER NOT NULL,
    failed INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE olm_sessions (
    session_id TEXT PRIMARY KEY,
    sender_key TEXT NOT NULL,
    pickle TEXT NOT NULL,
    last_used INTEGER NOT NULL
);
CREATE INDEX olm_by_key ON olm_sessions(sender_key, last_used);
CREATE TABLE inbound_sessions (
    session_id TEXT PRIMARY KEY,
    room_id TEXT NOT NULL,
    sender TEXT NOT NULL,
    sender_device TEXT NOT NULL,
    pickle TEXT NOT NULL,
    backed_up INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE outbound_sessions (
    room_id TEXT PRIMARY KEY,
    pickle TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    messages INTEGER NOT NULL,
    shared TEXT NOT NULL
);
CREATE TABLE devices (
    user TEXT NOT NULL,
    device_id TEXT NOT NULL,
    curve25519 TEXT NOT NULL,
    ed25519 TEXT NOT NULL,
    PRIMARY KEY (user, device_id)
);
CREATE TABLE identities (user TEXT PRIMARY KEY, identity_key TEXT NOT NULL);
"#,
    // 2: files for direct transfer.
    r#"
CREATE TABLE p2p_files (
    file_id TEXT PRIMARY KEY,
    info BLOB NOT NULL,
    hashes BLOB NOT NULL,
    seeding INTEGER NOT NULL
);
"#,
    // 3: conversations kept from the previous address (read only).
    r#"
ALTER TABLE rooms ADD COLUMN archived INTEGER NOT NULL DEFAULT 0;
"#,
    // 4: messages deleted only for me, in the order of deletion.
    r#"
CREATE TABLE dismissed (n INTEGER PRIMARY KEY, event_id TEXT NOT NULL UNIQUE);
"#,
    // 5: messages of all chats by time, for the search.
    r#"
CREATE INDEX events_by_time ON events(origin_ts) WHERE kind = 'message';
"#,
    // 6: reports that came to me: they have a list of their own and are not in the chats.
    r#"
CREATE TABLE reports (event_id TEXT PRIMARY KEY);
"#,
    // 7: messages that call me, by name or with everybody.
    r#"
CREATE TABLE mentions (
    event_id TEXT PRIMARY KEY,
    room_id TEXT NOT NULL,
    seq INTEGER NOT NULL,
    by_name INTEGER NOT NULL
);
CREATE INDEX mentions_by_room ON mentions(room_id, seq);
"#,
];

pub struct Store {
    conn: Mutex<Connection>,
    key: [u8; 32],
}

impl Store {
    /// Opens (or creates) the database and brings the schema to the latest version.
    pub fn open(path: &Path, key: [u8; 32]) -> CoreResult<Self> {
        if let Some(dir) = path.parent() {
            std::fs::create_dir_all(dir)
                .map_err(|e| CoreError::new(CoreErrorKind::Io, e.to_string()))?;
        }
        Self::with_conn(Connection::open(path)?, key)
    }

    /// An in-memory database, for tests.
    pub fn in_memory(key: [u8; 32]) -> CoreResult<Self> {
        Self::with_conn(Connection::open_in_memory()?, key)
    }

    fn with_conn(mut conn: Connection, key: [u8; 32]) -> CoreResult<Self> {
        conn.pragma_update(None, "journal_mode", "WAL")?;
        conn.pragma_update(None, "synchronous", "NORMAL")?;
        let version: i64 = conn.pragma_query_value(None, "user_version", |r| r.get(0))?;
        let version = usize::try_from(version).unwrap_or(usize::MAX);
        if version > MIGRATIONS.len() {
            return Err(CoreError::new(
                CoreErrorKind::Storage,
                "the database was created by a newer version of the app",
            ));
        }
        for (i, sql) in MIGRATIONS.iter().enumerate().skip(version) {
            let tx = conn.transaction()?;
            tx.execute_batch(sql)?;
            tx.pragma_update(
                None,
                "user_version",
                i64::try_from(i + 1).unwrap_or(i64::MAX),
            )?;
            tx.commit()?;
        }
        Ok(Self {
            conn: Mutex::new(conn),
            key,
        })
    }

    fn db(&self) -> MutexGuard<'_, Connection> {
        // A poisoned mutex means a thread crashed in the middle of a query; SQLite stays
        // consistent, so we go on.
        self.conn.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Encryption key for vodozemac pickles.
    pub fn pickle_key(&self) -> &[u8; 32] {
        &self.key
    }

    pub fn seal(&self, plain: &[u8]) -> Vec<u8> {
        aead::seal(&self.key, plain)
    }

    pub fn open_sealed(&self, data: &[u8]) -> CoreResult<Vec<u8>> {
        aead::open(&self.key, data)
    }

    // --- kv -------------------------------------------------------------

    pub fn kv_get(&self, key: &str) -> CoreResult<Option<Vec<u8>>> {
        Ok(self
            .db()
            .query_row("SELECT value FROM kv WHERE key = ?1", [key], |r| r.get(0))
            .optional()?)
    }

    pub fn kv_set(&self, key: &str, value: &[u8]) -> CoreResult<()> {
        self.db().execute(
            "INSERT INTO kv (key, value) VALUES (?1, ?2)
             ON CONFLICT(key) DO UPDATE SET value = excluded.value",
            params![key, value],
        )?;
        Ok(())
    }

    pub fn kv_delete(&self, key: &str) -> CoreResult<()> {
        self.db().execute("DELETE FROM kv WHERE key = ?1", [key])?;
        Ok(())
    }

    /// Removes everything whose key begins like this.
    pub fn kv_forget(&self, prefix: &str) -> CoreResult<()> {
        self.db().execute(
            "DELETE FROM kv WHERE substr(key, 1, length(?1)) = ?1",
            [prefix],
        )?;
        Ok(())
    }

    pub fn kv_i64(&self, key: &str) -> CoreResult<Option<i64>> {
        Ok(self
            .kv_get(key)?
            .and_then(|v| String::from_utf8(v).ok())
            .and_then(|s| s.parse().ok()))
    }

    pub fn kv_set_i64(&self, key: &str, v: i64) -> CoreResult<()> {
        self.kv_set(key, v.to_string().as_bytes())
    }
}

pub fn now_ms() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| i64::try_from(d.as_millis()).unwrap_or(i64::MAX))
        .unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn migrates_and_keeps_kv() {
        let s = Store::in_memory([1; 32]).expect("store");
        assert_eq!(s.kv_i64("pos").expect("get"), None);
        s.kv_set_i64("pos", 42).expect("set");
        s.kv_set_i64("pos", 43).expect("set");
        assert_eq!(s.kv_i64("pos").expect("get"), Some(43));
        let sealed = s.seal(b"secret");
        assert_eq!(s.open_sealed(&sealed).expect("open"), b"secret");
    }
}
