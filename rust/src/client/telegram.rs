//! A Telegram sticker pack by link: the server fetches it with its bot, here an own pack is made of
//! it (spec 03 §3.4.3).

use std::time::Duration;

use futures_util::{StreamExt, stream};
use koksha_proto::telegram::{TelegramSticker, TelegramStickerKind, TelegramStickerSet};

use super::stickers::{AT_ONCE, NewSticker, PACK_MAX, PackPart, StickerFile, TelegramSource};
use super::{Client, ClientUpdate, StickerPackRef, UpdateKind};
use crate::error::{CoreError, CoreResult, ErrorCode};

/// How long to wait before asking again.
const PAUSES: [Duration; 2] = if cfg!(test) {
    [Duration::ZERO; 2]
} else {
    [Duration::from_secs(1), Duration::from_secs(3)]
};

/// Pack name from `t.me/addstickers/Name`, `tg://addstickers?set=Name` or the name itself.
pub fn set_name(link: &str) -> Option<String> {
    let s = link.trim();
    let tail = match (s.rsplit_once("addstickers/"), s.rsplit_once("set=")) {
        (Some((_, t)), _) | (None, Some((_, t))) => t,
        _ => s,
    };
    let name = tail.split(['?', '&', '/', '#']).next().unwrap_or_default();
    (!name.is_empty()
        && name.len() <= 64
        && name.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_'))
    .then(|| name.to_owned())
}

fn bad(msg: &str) -> CoreError {
    CoreError::api(ErrorCode::BadRequest, msg)
}

/// Telegram or the server that helps to reach it may be busy for a moment: one of a hundred files
/// must not spoil the whole pack.
async fn patiently<T, F: Future<Output = CoreResult<T>>>(ask: impl Fn() -> F) -> CoreResult<T> {
    for pause in PAUSES {
        match ask().await {
            Err(e) if e.api_code == Some(ErrorCode::Unavailable) => tokio::time::sleep(pause).await,
            done => return done,
        }
    }
    ask().await
}

/// Where the uploaded stickers of an import that failed are kept.
fn unfinished(name: &str) -> String {
    format!("sticker.telegram.unfinished.{name}")
}

/// By what the same sticker is recognised later.
fn identity(s: &TelegramSticker) -> &str {
    // Servers before 0.1.7 do not send the constant one.
    if s.unique_id.is_empty() {
        &s.file_id
    } else {
        &s.unique_id
    }
}

fn source(set: &TelegramStickerSet) -> TelegramSource {
    TelegramSource {
        set: set.name.clone(),
        title: set.title.clone(),
        seen: set
            .stickers
            .iter()
            .map(|s| identity(s).to_owned())
            .collect(),
    }
}

/// What to do for an updated pack: take a sticker that is already there or download a new one.
#[derive(Debug, PartialEq)]
enum Plan {
    Keep(usize, Option<String>),
    Download(usize),
}

/// Compare a pack with the set. `have` is what is in the pack now: the Telegram identity and
/// whether it is an own sticker of the person. `None`: nothing has changed.
fn plan(
    have: &[(Option<&str>, bool)],
    seen: &[String],
    set: &[(&str, &str)],
    emoji: &[Option<&str>],
) -> Option<Vec<Plan>> {
    let mut plan = Vec::new();
    for (i, (id, mark)) in set.iter().enumerate() {
        match have.iter().position(|(h, _)| *h == Some(id)) {
            Some(at) => plan.push(Plan::Keep(
                at,
                Some((*mark).to_owned()).filter(|m| !m.is_empty()),
            )),
            // The person has removed it from the pack.
            None if seen.iter().any(|s| s == id) => {}
            None => plan.push(Plan::Download(i)),
        }
    }
    // Stickers the person has added stay, at the end.
    let own = have.iter().enumerate().filter(|(_, (_, own))| *own);
    plan.extend(own.map(|(at, _)| Plan::Keep(at, emoji[at].map(str::to_owned))));
    let same = plan.len() == have.len()
        && plan
            .iter()
            .enumerate()
            .all(|(i, p)| *p == Plan::Keep(i, emoji[i].map(str::to_owned)));
    (!same).then_some(plan)
}

impl Client {
    async fn telegram_set(&self, name: &str) -> CoreResult<TelegramStickerSet> {
        let path = ["telegram", "stickers", name];
        patiently(|| self.inner.api.get(&path, &[])).await
    }

    /// Download sticker number `i` of a set as it is; `None` if it cannot be shown.
    async fn telegram_sticker(
        &self,
        set: &str,
        i: usize,
        s: &TelegramSticker,
    ) -> CoreResult<Option<NewSticker>> {
        let path = ["telegram", "files", &s.file_id];
        let data = patiently(|| self.inner.api.download(&path)).await?;
        let (ext, data) = match s.kind {
            TelegramStickerKind::Image => ("webp", data),
            TelegramStickerKind::Animated => ("tgs", data),
            TelegramStickerKind::Video => {
                if !crate::video::is_video_sticker(&data) {
                    return Ok(None);
                }
                ("webm", data)
            }
        };
        Ok(Some(NewSticker {
            file_name: format!("{set}-{i}.{ext}"),
            data,
            emoji: Some(s.emoji.clone()).filter(|e| !e.is_empty()),
            telegram: Some(identity(s).to_owned()),
        }))
    }

    /// Download a Telegram pack and add it as an own pack.
    pub async fn import_telegram_pack(&self, link: &str) -> CoreResult<StickerPackRef> {
        let name = set_name(link).ok_or_else(|| bad("this is not a sticker pack link"))?;
        let set = self.telegram_set(&name).await?;
        let total = set.stickers.len();
        if total > PACK_MAX {
            return Err(bad("more than 120 stickers in the pack"));
        }
        let tell = |done: usize| {
            self.emit(ClientUpdate {
                room_id: Some(link.to_owned()),
                title: Some(set.title.clone()),
                body: Some(format!("{done}/{total}")),
                ..ClientUpdate::of(UpdateKind::StickerImport)
            });
        };
        tell(0);
        let mut files = self.unfinished_import(&name).await?;
        let added = self.finish_import(&name, &set, &mut files, tell).await;
        // The next attempt goes on from here: what is uploaded is not uploaded again.
        let left = if added.is_ok() { &[][..] } else { &files };
        let left = serde_json::to_vec(left).map_err(|_| bad("pack"))?;
        self.inner.store.kv_set(&unfinished(&name), &left)?;
        added
    }

    /// Stickers uploaded by an attempt that did not come to the end and still on the server.
    async fn unfinished_import(&self, name: &str) -> CoreResult<Vec<StickerFile>> {
        let kept = self.inner.store.kv_get(&unfinished(name))?;
        let mut files: Vec<StickerFile> = kept
            .and_then(|b| serde_json::from_slice(&b).ok())
            .unwrap_or_default();
        if !files.is_empty() {
            let there = self.own_uploads().await?;
            files.retain(|f| there.contains(f.file.uri()));
        }
        Ok(files)
    }

    /// Bring the stickers of the set that are not among `files` and make a pack of all of them.
    async fn finish_import(
        &self,
        name: &str,
        set: &TelegramStickerSet,
        files: &mut Vec<StickerFile>,
        tell: impl Fn(usize),
    ) -> CoreResult<StickerPackRef> {
        let missing: Vec<usize> = (0..set.stickers.len())
            .filter(|i| {
                let id = identity(&set.stickers[*i]);
                !files.iter().any(|f| f.telegram.as_deref() == Some(id))
            })
            .collect();
        let mut done = set.stickers.len() - missing.len();
        let mut coming = stream::iter(missing)
            .map(|i| async move {
                match self.telegram_sticker(name, i, &set.stickers[i]).await? {
                    Some(new) => self.upload_sticker(new).await.map(Some),
                    None => Ok(None),
                }
            })
            .buffered(AT_ONCE);
        while let Some(file) = coming.next().await {
            files.extend(file?);
            done += 1;
            tell(done);
        }
        drop(coming);
        if files.is_empty() {
            return Err(bad("the pack has no stickers that can be shown"));
        }
        let place = |f: &StickerFile| {
            let id = f.telegram.as_deref();
            set.stickers.iter().position(|s| Some(identity(s)) == id)
        };
        files.retain(|f| place(f).is_some());
        files.sort_by_key(place);
        self.new_uploaded_pack(&set.title, files.clone(), source(set))
            .await
    }

    /// Bring a pack imported from Telegram up to date; `false` if nothing has changed there.
    pub async fn update_telegram_pack(&self, pack: &StickerPackRef) -> CoreResult<bool> {
        let file = self.pack_file(pack).await?;
        let name = file
            .telegram_set()
            .ok_or_else(|| bad("the pack is not from Telegram"))?;
        let set = self.telegram_set(&name).await?;
        // Versions before 0.1.12 compressed video stickers a lot: they are taken anew.
        let video: Vec<&str> = set
            .stickers
            .iter()
            .filter(|s| s.kind == TelegramStickerKind::Video)
            .map(identity)
            .collect();
        let compressed: Vec<String> = file
            .stickers
            .iter()
            .filter(|s| s.file.is_webp())
            .filter_map(|s| s.telegram.clone())
            .filter(|t| video.contains(&t.as_str()))
            .collect();
        let have: Vec<_> = file
            .stickers
            .iter()
            // Packs of older versions know only the name of the picture.
            .map(|s| {
                let own = s.telegram.is_none() && s.imported_from() != Some(&name);
                let id = s.telegram.as_deref();
                (id.filter(|t| !compressed.iter().any(|c| c == t)), own)
            })
            .collect();
        let emoji: Vec<_> = file.stickers.iter().map(|s| s.emoji.as_deref()).collect();
        let now: Vec<_> = set
            .stickers
            .iter()
            .map(|s| (identity(s), s.emoji.as_str()))
            .collect();
        let before = file.telegram.clone();
        let seen: Vec<String> = before
            .iter()
            .flat_map(|t| &t.seen)
            .filter(|s| !compressed.contains(s))
            .cloned()
            .collect();
        let plan = plan(&have, &seen, &now, &emoji);
        let renamed = before.as_ref().is_some_and(|t| t.title != set.title);
        if plan.is_none() && !renamed {
            return Ok(false);
        }
        let mut parts = Vec::new();
        for p in plan.unwrap_or_else(|| {
            (0..file.stickers.len())
                .map(|i| Plan::Keep(i, file.stickers[i].emoji.clone()))
                .collect()
        }) {
            match p {
                Plan::Keep(at, emoji) => parts.push(PackPart::Ready(StickerFile {
                    emoji,
                    ..file.stickers[at].clone()
                })),
                Plan::Download(i) => parts.extend(
                    self.telegram_sticker(&name, i, &set.stickers[i])
                        .await?
                        .map(PackPart::New),
                ),
            }
        }
        if parts.is_empty() {
            return Err(bad("the pack has no stickers that can be shown"));
        }
        // A name given by the person stays.
        let title = match &before {
            Some(t) if t.title == file.name => &set.title,
            _ => &file.name,
        };
        self.update_pack(pack, title, parts, source(&set)).await?;
        Ok(true)
    }

    /// Update every pack from Telegram, at most once a day. One that fails does not stop the
    /// others.
    pub async fn update_telegram_packs(&self) -> CoreResult<()> {
        const KEY: &str = "sticker.telegram.checked.2";
        const DAY: u64 = 24 * 3600;
        self.recognize_own_packs().await?;
        let now = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map_or(0, |d| d.as_secs());
        let last = self
            .inner
            .store
            .kv_get(KEY)?
            .and_then(|b| String::from_utf8(b).ok()?.parse::<u64>().ok());
        if last.is_some_and(|t| t <= now && now - t < DAY) {
            return Ok(());
        }
        let mut reached = true;
        for pack in self.sticker_packs().iter().filter(|p| p.own) {
            let known = self
                .pack_file(pack)
                .await
                .is_ok_and(|f| f.telegram_set().is_some());
            if known && self.update_telegram_pack(pack).await.is_err() {
                reached = false;
            }
        }
        // Without a connection the next attempt is sooner.
        if reached {
            self.inner.store.kv_set(KEY, now.to_string().as_bytes())?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::{CoreError, ErrorCode, patiently};
    use super::{Plan, plan, set_name};

    #[test]
    fn names_from_links() {
        for s in [
            "https://t.me/addstickers/Cats_by_bot",
            "tg://addstickers?set=Cats_by_bot",
            " Cats_by_bot ",
            "t.me/addstickers/Cats_by_bot?x=1",
        ] {
            assert_eq!(set_name(s).as_deref(), Some("Cats_by_bot"), "{s}");
        }
        assert_eq!(set_name("https://example.com/x y"), None);
    }

    #[test]
    fn update_follows_the_set_and_respects_the_person() {
        let keep = |i: usize, e: &str| Plan::Keep(i, Some(e.to_owned()));
        let have = [(Some("a"), false), (Some("b"), false), (None, true)];
        let emoji = [Some("1"), Some("2"), Some("9")];
        let seen = ["a", "b", "x"].map(String::from);
        // "x" was removed by the person: that is not a change.
        let set = [("a", "1"), ("b", "2"), ("x", "3")];
        assert_eq!(plan(&have, &seen, &set, &emoji), None);
        // "a" is gone, "c" is new, "b" has another emoji, the own sticker stays.
        assert_eq!(
            plan(&have, &seen, &[("c", "4"), ("b", "5")], &emoji),
            Some(vec![Plan::Download(0), keep(1, "5"), keep(2, "9")])
        );
        // A pack of an older version: everything is taken anew.
        assert_eq!(
            plan(&[(None, false)], &[], &[("a", "1")], &[Some("1")]),
            Some(vec![Plan::Download(0)])
        );
    }

    #[tokio::test]
    async fn a_busy_helper_is_asked_again() {
        let asked = std::cell::Cell::new(0);
        let answer = |good_at: u32, code: ErrorCode| {
            let asked = &asked;
            move || async move {
                asked.set(asked.get() + 1);
                if asked.get() == good_at {
                    return Ok(asked.get());
                }
                Err(CoreError::api(code, ""))
            }
        };
        assert_eq!(
            patiently(answer(3, ErrorCode::Unavailable)).await.ok(),
            Some(3)
        );
        asked.set(0);
        assert!(patiently(answer(9, ErrorCode::Unavailable)).await.is_err());
        assert_eq!(asked.replace(0), 3);
        assert!(patiently(answer(9, ErrorCode::NotFound)).await.is_err());
        assert_eq!(asked.get(), 1);
    }
}
