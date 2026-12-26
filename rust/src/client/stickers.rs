//! Sticker packs (spec 03 §3.4.3): a pack is an encrypted file with JSON, pictures are separate
//! encrypted files, references to own and added packs are in `prefs.enc` (`stickers`). The server
//! knows nothing about stickers.

use futures_util::{StreamExt, TryStreamExt, stream};
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use super::files::guess_mime;
use super::{
    Attachment, Client, ClientUpdate, Sticker, StickerInfo, StickerPack, StickerPackRef, UpdateKind,
};
use crate::crypto::random_id;
use crate::error::{CoreError, CoreResult, ErrorCode};

/// The largest sticker picture and the largest pack.
pub const STICKER_MAX_BYTES: u64 = 512 * 1024;
pub const PACK_MAX: usize = 120;
/// How many stickers are downloaded or uploaded at the same time.
pub(super) const AT_ONCE: usize = 4;
const NAME_MAX: usize = 64;
const PACK_FILE: &str = "stickers.json";

/// A reference to a pack in `prefs.enc` and in a message.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub(super) struct PackLink {
    pub uri: String,
    pub key: String,
    pub sha256: String,
    #[serde(default)]
    pub name: String,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub own: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub(super) struct PackFile {
    v: u32,
    pub name: String,
    pub stickers: Vec<StickerFile>,
    /// Where the pack was imported from.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub telegram: Option<TelegramSource>,
}

/// The Telegram set of a pack as of the last import or update.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub(super) struct TelegramSource {
    pub set: String,
    pub title: String,
    /// Which stickers there were: those the person removed do not come back.
    pub seen: Vec<String>,
}

impl PackFile {
    /// The Telegram set. Packs imported before 0.1.10 do not say it, but their pictures are named
    /// `<set>-<number>`.
    pub fn telegram_set(&self) -> Option<String> {
        if let Some(t) = &self.telegram {
            return Some(t.set.clone());
        }
        let mut sets = self.stickers.iter().filter_map(StickerFile::imported_from);
        let first = sets.next()?.to_owned();
        sets.all(|s| s == first).then_some(first)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub(super) struct StickerFile {
    pub id: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub emoji: Option<String>,
    /// Which sticker of the Telegram set it is.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub telegram: Option<String>,
    pub file: FileJson,
}

impl StickerFile {
    /// The set in the picture name `<set>-<number>.webp`.
    pub fn imported_from(&self) -> Option<&str> {
        let (stem, ext) = self.file.name.rsplit_once('.')?;
        let (set, number) = stem.rsplit_once('-')?;
        (matches!(ext, "webp" | "tgs" | "webm")
            && !number.is_empty()
            && number.bytes().all(|b| b.is_ascii_digit())
            && super::telegram::set_name(set).as_deref() == Some(set))
        .then_some(set)
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub(super) struct FileJson {
    uri: String,
    name: String,
    mime: String,
    size: u64,
    key: String,
    sha256: String,
}

impl FileJson {
    pub fn uri(&self) -> &str {
        &self.uri
    }

    pub fn is_webp(&self) -> bool {
        self.mime == "image/webp"
    }
}

impl From<&Attachment> for FileJson {
    fn from(a: &Attachment) -> Self {
        Self {
            uri: a.uri.clone(),
            name: a.name.clone(),
            mime: a.mime.clone(),
            size: a.size,
            key: a.key.clone(),
            sha256: a.sha256.clone(),
        }
    }
}

impl From<FileJson> for Attachment {
    fn from(f: FileJson) -> Self {
        Self {
            uri: f.uri,
            name: f.name,
            mime: f.mime,
            size: f.size,
            key: f.key,
            sha256: f.sha256,
        }
    }
}

impl From<&PackLink> for StickerPackRef {
    fn from(l: &PackLink) -> Self {
        Self {
            uri: l.uri.clone(),
            key: l.key.clone(),
            sha256: l.sha256.clone(),
            name: l.name.clone(),
            own: l.own,
        }
    }
}

impl From<&StickerPackRef> for PackLink {
    fn from(r: &StickerPackRef) -> Self {
        Self {
            uri: r.uri.clone(),
            key: r.key.clone(),
            sha256: r.sha256.clone(),
            name: r.name.clone(),
            own: r.own,
        }
    }
}

/// Picture of a new sticker.
pub(super) struct NewSticker {
    pub file_name: String,
    pub data: Vec<u8>,
    pub emoji: Option<String>,
    pub telegram: Option<String>,
}

/// A sticker of an updated pack: one that was there or a new one.
pub(super) enum PackPart {
    Ready(StickerFile),
    New(NewSticker),
}

fn bad(msg: &str) -> CoreError {
    CoreError::api(ErrorCode::BadRequest, msg)
}

/// Where the local copy of a pack is.
fn pack_cache(sha256: &str) -> String {
    format!("sticker.pack.{sha256}")
}

fn link_attachment(l: &PackLink) -> Attachment {
    Attachment {
        uri: l.uri.clone(),
        name: PACK_FILE.into(),
        mime: "application/json".into(),
        size: 0,
        key: l.key.clone(),
        sha256: l.sha256.clone(),
    }
}

/// A sticker from message content: `{sticker: {pack, id, emoji?}}`.
pub(super) fn sticker_of(content: &Value) -> Option<(PackLink, String, Option<String>)> {
    let s = content.get("sticker")?;
    let pack: PackLink = serde_json::from_value(s.get("pack")?.clone()).ok()?;
    let id = s.get("id")?.as_str()?.to_owned();
    let emoji = s.get("emoji").and_then(Value::as_str).map(str::to_owned);
    Some((PackLink { own: false, ..pack }, id, emoji))
}

impl Client {
    fn pack_links(&self) -> Vec<PackLink> {
        self.chat_prefs()
            .extra
            .get("stickers")
            .and_then(|v| serde_json::from_value(v.clone()).ok())
            .unwrap_or_default()
    }

    /// Own and added packs in panel order.
    pub fn sticker_packs(&self) -> Vec<StickerPackRef> {
        self.pack_links().iter().map(StickerPackRef::from).collect()
    }

    pub(super) fn sticker_info(&self, content: &Value) -> Option<StickerInfo> {
        let (pack, id, emoji) = sticker_of(content)?;
        let added = self.pack_links().iter().any(|l| l.uri == pack.uri);
        Some(StickerInfo {
            pack: StickerPackRef::from(&pack),
            id,
            emoji,
            added,
        })
    }

    async fn save_links(&self, change: impl FnOnce(&mut Vec<PackLink>)) -> CoreResult<()> {
        self.update_prefs(|p| {
            let mut links: Vec<PackLink> = p
                .extra
                .get("stickers")
                .and_then(|v| serde_json::from_value(v.clone()).ok())
                .unwrap_or_default();
            change(&mut links);
            p.extra.insert("stickers".into(), json!(links));
        })
        .await?;
        self.emit(ClientUpdate::of(UpdateKind::Stickers));
        Ok(())
    }

    /// A whole pack (from the local copy or the server).
    pub async fn sticker_pack(&self, pack: &StickerPackRef) -> CoreResult<StickerPack> {
        let file = self.pack_file(pack).await?;
        Ok(StickerPack {
            telegram: file.telegram_set(),
            pack: StickerPackRef {
                name: file.name,
                ..pack.clone()
            },
            stickers: file
                .stickers
                .into_iter()
                .map(|s| Sticker {
                    id: s.id,
                    emoji: s.emoji,
                    file: s.file.into(),
                })
                .collect(),
        })
    }

    pub(super) async fn pack_file(&self, pack: &StickerPackRef) -> CoreResult<PackFile> {
        let link = PackLink::from(pack);
        let cache = pack_cache(&link.sha256);
        let bytes = match self.inner.store.kv_get(&cache)? {
            Some(b) => b,
            None => {
                let b = self.download_bytes(&link_attachment(&link)).await?;
                self.inner.store.kv_set(&cache, &b)?;
                b
            }
        };
        serde_json::from_slice(&bytes).map_err(|_| bad("this is not a sticker pack"))
    }

    pub(super) async fn upload_sticker(&self, new: NewSticker) -> CoreResult<StickerFile> {
        let NewSticker {
            file_name,
            data,
            emoji,
            telegram,
        } = new;
        if !matches!(
            guess_mime(&file_name),
            "image/png" | "image/webp" | "image/gif" | "video/webm" | "application/x-tgsticker"
        ) {
            return Err(bad("a sticker must be PNG, WebP or GIF"));
        }
        if data.len() as u64 > STICKER_MAX_BYTES {
            return Err(bad("the sticker is larger than 512 KB"));
        }
        let att = self.upload_bytes(file_name, data).await?;
        Ok(StickerFile {
            id: random_id(),
            emoji,
            telegram,
            file: FileJson::from(&att),
        })
    }

    /// Uploads pictures and the pack; returns a reference to the new pack.
    async fn upload_pack(
        &self,
        name: &str,
        keep: Vec<StickerFile>,
        add: Vec<NewSticker>,
        telegram: Option<TelegramSource>,
    ) -> CoreResult<PackLink> {
        let name: String = name.trim().chars().take(NAME_MAX).collect();
        if name.is_empty() {
            return Err(bad("the pack has no name"));
        }
        if keep.len() + add.len() > PACK_MAX {
            return Err(bad("more than 120 stickers in the pack"));
        }
        let mut stickers = keep;
        let new: Vec<StickerFile> = stream::iter(add)
            .map(|new| self.upload_sticker(new))
            .buffered(AT_ONCE)
            .try_collect()
            .await?;
        stickers.extend(new);
        if stickers.is_empty() {
            return Err(bad("no stickers in the pack"));
        }
        let file = PackFile {
            v: 1,
            name: name.clone(),
            stickers,
            telegram,
        };
        let bytes = serde_json::to_vec(&file).map_err(|_| bad("pack"))?;
        let att = self.upload_bytes(PACK_FILE.into(), bytes.clone()).await?;
        self.inner.store.kv_set(&pack_cache(&att.sha256), &bytes)?;
        Ok(PackLink {
            uri: att.uri,
            key: att.key,
            sha256: att.sha256,
            name,
            own: true,
        })
    }

    /// Create an own pack from pictures.
    pub async fn create_sticker_pack(
        &self,
        name: &str,
        paths: Vec<String>,
    ) -> CoreResult<StickerPackRef> {
        self.new_sticker_pack(name, read_all(paths).await?, None)
            .await
    }

    pub(super) async fn new_sticker_pack(
        &self,
        name: &str,
        add: Vec<NewSticker>,
        telegram: Option<TelegramSource>,
    ) -> CoreResult<StickerPackRef> {
        let link = self.upload_pack(name, Vec::new(), add, telegram).await?;
        self.add_own_pack(link).await
    }

    /// A new own pack of stickers that are already uploaded.
    pub(super) async fn new_uploaded_pack(
        &self,
        name: &str,
        stickers: Vec<StickerFile>,
        telegram: TelegramSource,
    ) -> CoreResult<StickerPackRef> {
        let link = self
            .upload_pack(name, stickers, Vec::new(), Some(telegram))
            .await?;
        self.add_own_pack(link).await
    }

    async fn add_own_pack(&self, link: PackLink) -> CoreResult<StickerPackRef> {
        let r = StickerPackRef::from(&link);
        self.save_links(|l| l.push(link)).await?;
        Ok(r)
    }

    /// Change an own pack: name, which stickers to keep, which to add. A new pack takes the place
    /// of the previous one (others keep the previous version).
    pub async fn edit_sticker_pack(
        &self,
        pack: &StickerPackRef,
        name: &str,
        keep: Vec<Sticker>,
        add_paths: Vec<String>,
    ) -> CoreResult<StickerPackRef> {
        self.replace_pack(pack, name, keep, read_all(add_paths).await?)
            .await
    }

    /// Put a picture from memory into an own pack; without a pack, into a new one called `name`.
    pub async fn add_sticker_image(
        &self,
        pack: Option<StickerPackRef>,
        name: &str,
        data: Vec<u8>,
        emoji: Option<String>,
    ) -> CoreResult<StickerPackRef> {
        let add = vec![NewSticker {
            file_name: format!("sticker.{}", image_ext(&data)),
            data,
            emoji,
            telegram: None,
        }];
        match pack {
            Some(p) => {
                let full = self.sticker_pack(&p).await?;
                self.replace_pack(&p, &full.pack.name, full.stickers, add)
                    .await
            }
            None => self.new_sticker_pack(name, add, None).await,
        }
    }

    /// Copy one of someone's stickers: the picture is uploaded anew, so it stays even if the author
    /// deletes theirs.
    pub async fn copy_sticker(
        &self,
        sticker: &Attachment,
        emoji: Option<String>,
        pack: Option<StickerPackRef>,
        name: &str,
    ) -> CoreResult<StickerPackRef> {
        let data = self.download_bytes(sticker).await?;
        self.add_sticker_image(pack, name, data, emoji).await
    }

    async fn replace_pack(
        &self,
        pack: &StickerPackRef,
        name: &str,
        keep: Vec<Sticker>,
        add: Vec<NewSticker>,
    ) -> CoreResult<StickerPackRef> {
        // A pack from Telegram stays one after editing.
        let before = self.pack_file(pack).await?;
        let keep = keep
            .iter()
            .map(|s| StickerFile {
                id: s.id.clone(),
                emoji: s.emoji.clone(),
                telegram: before
                    .stickers
                    .iter()
                    .find(|b| b.id == s.id)
                    .and_then(|b| b.telegram.clone()),
                file: FileJson::from(&s.file),
            })
            .collect();
        let link = self.upload_pack(name, keep, add, before.telegram).await?;
        let r = StickerPackRef::from(&link);
        let old = pack.uri.clone();
        self.save_links(|l| match l.iter().position(|x| x.uri == old) {
            Some(i) => l[i] = link,
            None => l.push(link),
        })
        .await?;
        Ok(r)
    }

    /// The pack as it should be now, in place of `pack`; if another device has already replaced or
    /// removed it, nothing changes.
    pub(super) async fn update_pack(
        &self,
        pack: &StickerPackRef,
        name: &str,
        stickers: Vec<PackPart>,
        telegram: TelegramSource,
    ) -> CoreResult<()> {
        let mut files = Vec::new();
        for part in stickers {
            files.push(match part {
                PackPart::Ready(s) => s,
                PackPart::New(s) => self.upload_sticker(s).await?,
            });
        }
        let link = self
            .upload_pack(name, files, Vec::new(), Some(telegram))
            .await?;
        let old = pack.uri.clone();
        self.save_links(|l| {
            if let Some(x) = l.iter_mut().find(|x| x.uri == old) {
                *x = link;
            }
        })
        .await
    }

    /// Add someone's pack (for example, from a received sticker).
    pub async fn add_sticker_pack(&self, pack: &StickerPackRef) -> CoreResult<StickerPackRef> {
        let full = self.sticker_pack(pack).await?;
        // An own pack that was removed from the panel comes back as an own one.
        let own = self
            .own_uploads()
            .await
            .is_ok_and(|f| f.contains(&pack.uri));
        let link = PackLink {
            own,
            ..PackLink::from(&full.pack)
        };
        let r = StickerPackRef::from(&link);
        self.save_links(|l| {
            if !l.iter().any(|x| x.uri == link.uri) {
                l.push(link);
            }
        })
        .await?;
        Ok(r)
    }

    /// Remove a pack from the own panel.
    pub async fn remove_sticker_pack(&self, uri: &str) -> CoreResult<()> {
        self.save_links(|l| l.retain(|x| x.uri != uri)).await
    }

    /// Delete an own pack with its files from the server: nobody sees its stickers any more, also
    /// the ones already sent. Files that other own packs use stay.
    pub async fn delete_sticker_pack(&self, pack: &StickerPackRef) -> CoreResult<()> {
        let mut files = match self.pack_file(pack).await {
            Ok(f) => f.stickers.into_iter().map(|s| s.file.uri).collect(),
            // The pack itself is gone already, only the link is left.
            Err(e) if e.api_code == Some(ErrorCode::NotFound) => Vec::new(),
            Err(e) => return Err(e),
        };
        for other in self.sticker_packs() {
            if other.own && other.uri != pack.uri {
                let used = self.pack_file(&other).await?.stickers;
                files.retain(|uri| !used.iter().any(|s| s.file.uri == *uri));
            }
        }
        // The pack goes last: if the connection breaks, the deletion can be repeated.
        files.push(pack.uri.clone());
        self.delete_server_files(&files).await?;
        self.inner.store.kv_delete(&pack_cache(&pack.sha256))?;
        self.remove_sticker_pack(&pack.uri).await
    }

    /// Older versions added an own pack from a sent sticker as someone else's one, and it was no
    /// longer edited or updated.
    pub(super) async fn recognize_own_packs(&self) -> CoreResult<()> {
        if self.sticker_packs().iter().all(|p| p.own) {
            return Ok(());
        }
        let mine = self.own_uploads().await?;
        if self
            .sticker_packs()
            .iter()
            .any(|p| !p.own && mine.contains(&p.uri))
        {
            self.save_links(|l| {
                for x in l {
                    x.own |= mine.contains(&x.uri);
                }
            })
            .await?;
        }
        Ok(())
    }

    /// Send a sticker; returns `txn_id`.
    pub fn send_sticker(
        &self,
        room_id: &str,
        pack: &StickerPackRef,
        sticker: &Sticker,
    ) -> CoreResult<String> {
        let link = PackLink {
            own: false,
            ..PackLink::from(pack)
        };
        let mut s = json!({ "pack": link, "id": sticker.id });
        if let Some(e) = &sticker.emoji {
            s["emoji"] = json!(e);
        }
        let content = json!({
            "body": "",
            "sticker": s,
            "attachments": [serde_json::to_value(FileJson::from(&sticker.file)).unwrap_or_default()],
        });
        self.queue_message(room_id, content)
    }
}

/// File extension by the first bytes of a picture.
fn image_ext(data: &[u8]) -> &'static str {
    match data {
        [0x89, b'P', b'N', b'G', ..] => "png",
        [b'G', b'I', b'F', ..] => "gif",
        [0x1f, 0x8b, ..] => "tgs",
        [0x1a, 0x45, 0xdf, 0xa3, ..] => "webm",
        _ => "webp",
    }
}

async fn read_all(paths: Vec<String>) -> CoreResult<Vec<NewSticker>> {
    let mut out = Vec::with_capacity(paths.len());
    for p in paths {
        let path = std::path::Path::new(&p);
        let data = tokio::fs::read(path)
            .await
            .map_err(|e| CoreError::new(crate::error::CoreErrorKind::Io, e.to_string()))?;
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_else(|| "sticker.png".into());
        out.push(NewSticker {
            file_name: name,
            data,
            emoji: None,
            telegram: None,
        });
    }
    Ok(out)
}
