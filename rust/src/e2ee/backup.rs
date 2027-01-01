//! Backup of incoming Megolm session keys on the server (spec 05 §5.5). Encrypted with a subkey of
//! `backup_key` (derived from the password), the server sees only the size.

use koksha_proto::ErrorCode;
use koksha_proto::encoding::{b64_decode, b64_encode};
use koksha_proto::keys::KeyBackupBlob;
use serde::{Deserialize, Serialize};
use vodozemac::megolm::{
    ExportedSessionKey, InboundGroupSession, InboundGroupSessionPickle,
    SessionConfig as MegolmConfig,
};

use super::{Machine, crypto_err};
use crate::crypto::aead;
use crate::error::{CoreErrorKind, CoreResult};
use crate::journal;
use crate::net::Method;
use crate::store::InboundRow;

const ALGORITHM: &str = "koksha.megolm_backup.v1";

#[derive(Serialize, Deserialize)]
struct Entry {
    session_id: String,
    room_id: String,
    sender: String,
    sender_device: String,
    key: String,
}

impl Machine {
    /// The version and the contents. A backup sealed under another key is as good as none: the
    /// password was reset by the phrase, and nobody can open it any more.
    async fn fetch_backup(&self) -> CoreResult<(i64, Vec<Entry>)> {
        match self
            .api
            .get_large::<KeyBackupBlob>(&["keys", "backup"])
            .await
        {
            Ok(b) if b.algorithm == ALGORITHM => {
                let sealed = b64_decode(&b.data).map_err(crypto_err)?;
                let Ok(plain) = aead::open(&self.room_backup_key(), &sealed) else {
                    journal::add(
                        "Keys",
                        "the backup is under another password, starting anew",
                    );
                    return Ok((b.version, Vec::new()));
                };
                let entries = serde_json::from_slice(&plain).map_err(crypto_err)?;
                Ok((b.version, entries))
            }
            Ok(b) => Ok((b.version, Vec::new())),
            Err(e) if e.kind == CoreErrorKind::Api && e.api_code == Some(ErrorCode::NotFound) => {
                Ok((0, Vec::new()))
            }
            Err(e) => Err(e),
        }
    }

    /// Adds sessions from the backup that are missing locally. Returns their ids.
    fn import_entries(&self, entries: &[Entry]) -> CoreResult<Vec<String>> {
        let mut added = Vec::new();
        for e in entries {
            if self.store.inbound_session(&e.session_id)?.is_some() {
                continue;
            }
            let Ok(key) = ExportedSessionKey::from_base64(&e.key) else {
                continue;
            };
            let s = InboundGroupSession::import(&key, MegolmConfig::version_1());
            if s.session_id() != e.session_id {
                continue;
            }
            self.store.save_inbound_session(
                &InboundRow {
                    session_id: e.session_id.clone(),
                    room_id: e.room_id.clone(),
                    sender: e.sender.clone(),
                    sender_device: e.sender_device.clone(),
                    pickle: s.pickle().encrypt(self.store.pickle_key()),
                },
                true,
            )?;
            added.push(e.session_id.clone());
        }
        Ok(added)
    }

    /// Loads sessions from the backup (after logging in on a new device).
    pub async fn restore_backup(&self) -> CoreResult<Vec<String>> {
        let _flow = self.flow.lock().await;
        let (_, entries) = self.fetch_backup().await?;
        self.import_entries(&entries)
    }

    /// Sends new sessions to the backup (merged with what is already there).
    pub async fn upload_backup(&self) -> CoreResult<()> {
        let _flow = self.flow.lock().await;
        if !self.store.has_unbacked_sessions()? {
            return Ok(());
        }
        let mut last = None;
        for _ in 0..3 {
            let (version, remote) = self.fetch_backup().await?;
            self.import_entries(&remote)?;
            let mut entries = Vec::new();
            for r in self.store.all_inbound_sessions()? {
                let s = InboundGroupSession::from_pickle(
                    InboundGroupSessionPickle::from_encrypted(&r.pickle, self.store.pickle_key())
                        .map_err(crypto_err)?,
                );
                entries.push(Entry {
                    key: s.export_at_first_known_index().to_base64(),
                    session_id: r.session_id,
                    room_id: r.room_id,
                    sender: r.sender,
                    sender_device: r.sender_device,
                });
            }
            let plain = serde_json::to_vec(&entries).map_err(crypto_err)?;
            let blob = KeyBackupBlob {
                version: version + 1,
                algorithm: ALGORITHM.into(),
                data: b64_encode(&aead::seal(&self.room_backup_key(), &plain)),
            };
            match self
                .api
                .call(Method::PUT, &["keys", "backup"], Some(&blob))
                .await
            {
                Ok(()) => return self.store.mark_all_backed_up(),
                // Another device wrote the backup meanwhile: merge and repeat.
                Err(e) if e.api_code == Some(ErrorCode::Conflict) => last = Some(e),
                Err(e) => return Err(e),
            }
        }
        Err(last.unwrap_or_else(|| crypto_err("backup of keys")))
    }
}
