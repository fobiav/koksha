//! Space for files on the own server (spec 03 §3.5): own uploads with names known only to the
//! device, and deleting them.

use std::collections::{HashMap, HashSet};

use koksha_proto::files::{MyFiles, parse_file_uri};
use serde_json::Value;

use super::Client;
use super::types::{ServerFile, ServerFileKind, ServerFiles};
use crate::error::{CoreResult, ErrorCode};
use crate::net::Method;

/// What is known about a file from own messages and packs.
struct Known {
    name: String,
    mime: String,
    room_id: Option<String>,
    kind: ServerFileKind,
}

impl Client {
    /// Own uploads on the home server, newest first, and the space used.
    pub async fn server_files(&self) -> CoreResult<ServerFiles> {
        let mine: MyFiles = self.inner.api.get(&["files"], &[]).await?;
        let known = self.known_files().await;
        let files = mine
            .files
            .into_iter()
            .map(|f| {
                let k = known.get(&f.uri);
                ServerFile {
                    name: k.map(|k| k.name.clone()),
                    mime: k.map(|k| k.mime.clone()),
                    room_id: k.and_then(|k| k.room_id.clone()),
                    kind: k.map_or(ServerFileKind::Unknown, |k| k.kind),
                    uri: f.uri,
                    size: f.size,
                    created_at: f.created_at,
                }
            })
            .collect();
        Ok(ServerFiles {
            files,
            used: mine.used,
            quota: mine.quota,
        })
    }

    /// Addresses of own uploads.
    pub(super) async fn own_uploads(&self) -> CoreResult<HashSet<String>> {
        let mine: MyFiles = self.inner.api.get(&["files"], &[]).await?;
        Ok(mine.files.into_iter().map(|f| f.uri).collect())
    }

    /// Delete own uploads. Already deleted and foreign ones are skipped.
    pub async fn delete_server_files(&self, uris: &[String]) -> CoreResult<()> {
        for uri in uris {
            let Some((_, id)) = parse_file_uri(uri) else {
                continue;
            };
            match self
                .inner
                .api
                .call::<()>(Method::DELETE, &["files", id], None)
                .await
            {
                Ok(()) => {}
                Err(e) if e.api_code == Some(ErrorCode::NotFound) => {}
                Err(e) => return Err(e),
            }
        }
        Ok(())
    }

    /// File names from own messages (local database) and own sticker packs.
    async fn known_files(&self) -> HashMap<String, Known> {
        let mut out = HashMap::new();
        for pack in self.sticker_packs().into_iter().filter(|p| p.own) {
            out.insert(
                pack.uri.clone(),
                Known {
                    name: pack.name.clone(),
                    mime: "application/json".into(),
                    room_id: None,
                    kind: ServerFileKind::StickerPack,
                },
            );
            if let Ok(full) = self.sticker_pack(&pack).await {
                for s in full.stickers {
                    out.insert(
                        s.file.uri.clone(),
                        Known {
                            name: s.emoji.unwrap_or_else(|| pack.name.clone()),
                            mime: s.file.mime,
                            room_id: None,
                            kind: ServerFileKind::Sticker,
                        },
                    );
                }
            }
        }
        let rooms = self.inner.store.rooms().unwrap_or_default();
        let avatars = rooms
            .into_iter()
            .filter_map(|r| Some((r.name.unwrap_or_default(), Some(r.room_id), r.avatar?)))
            .chain(
                self.avatar_of(self.me())
                    .map(|a| (self.display_name(self.me()), None, a)),
            );
        for (name, room_id, uri) in avatars {
            out.entry(uri).or_insert_with(|| Known {
                name,
                mime: "image/png".into(),
                room_id,
                kind: ServerFileKind::Avatar,
            });
        }
        let bodies = self.inner.store.own_bodies(self.me()).unwrap_or_default();
        for (room_id, body) in bodies {
            let atts = body
                .get("content")
                .and_then(|c| c.get("attachments"))
                .and_then(Value::as_array);
            for a in atts.into_iter().flatten() {
                let Some(uri) = a.get("uri").and_then(Value::as_str) else {
                    continue;
                };
                // A sticker from a pack sent as a message is already known.
                out.entry(uri.to_owned()).or_insert_with(|| Known {
                    name: a
                        .get("name")
                        .and_then(Value::as_str)
                        .unwrap_or("file")
                        .to_owned(),
                    mime: a
                        .get("mime")
                        .and_then(Value::as_str)
                        .unwrap_or("application/octet-stream")
                        .to_owned(),
                    room_id: Some(room_id.clone()),
                    kind: ServerFileKind::Message,
                });
            }
        }
        out
    }
}
