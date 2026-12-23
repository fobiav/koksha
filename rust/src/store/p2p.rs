//! Files for direct transfer lying on this device.

use std::path::PathBuf;

use rusqlite::{OptionalExtension, params};
use serde::{Deserialize, Serialize};

use super::Store;
use super::events::json_err;
use crate::client::LocalFile;
use crate::error::CoreResult;
use crate::p2p::pieces::Meta;

/// What is stored encrypted: the file name and path are personal data.
#[derive(Serialize, Deserialize)]
struct Info {
    meta: Meta,
    room_id: String,
    sender: String,
    path: PathBuf,
}

impl Store {
    pub fn save_p2p(&self, f: &LocalFile, hashes: &[u8]) -> CoreResult<()> {
        let info = Info {
            meta: f.meta.clone(),
            room_id: f.room_id.clone(),
            sender: f.sender.clone(),
            path: f.path.clone(),
        };
        let sealed = self.seal(&serde_json::to_vec(&info).map_err(json_err)?);
        self.db().execute(
            "INSERT OR REPLACE INTO p2p_files (file_id, info, hashes, seeding)
             VALUES (?1, ?2, ?3, ?4)",
            params![f.meta.id, sealed, hashes, f.seeding],
        )?;
        Ok(())
    }

    pub fn p2p_file(&self, id: &str) -> CoreResult<Option<LocalFile>> {
        let row: Option<(Vec<u8>, bool)> = self
            .db()
            .query_row(
                "SELECT info, seeding FROM p2p_files WHERE file_id = ?1",
                [id],
                |r| Ok((r.get(0)?, r.get(1)?)),
            )
            .optional()?;
        let Some((sealed, seeding)) = row else {
            return Ok(None);
        };
        let info: Info = serde_json::from_slice(&self.open_sealed(&sealed)?).map_err(json_err)?;
        Ok(Some(LocalFile {
            meta: info.meta,
            room_id: info.room_id,
            sender: info.sender,
            path: info.path,
            seeding,
        }))
    }

    pub fn p2p_hashes(&self, id: &str) -> CoreResult<Option<Vec<u8>>> {
        Ok(self
            .db()
            .query_row(
                "SELECT hashes FROM p2p_files WHERE file_id = ?1",
                [id],
                |r| r.get(0),
            )
            .optional()?)
    }

    pub fn set_p2p_seeding(&self, id: &str, on: bool) -> CoreResult<()> {
        self.db().execute(
            "UPDATE p2p_files SET seeding = ?2 WHERE file_id = ?1",
            params![id, on],
        )?;
        Ok(())
    }
}
