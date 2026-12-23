//! A Telegram sticker pack by link: the server fetches it with its bot, here an own pack is made of
//! it (spec 03 §3.4.3).

use koksha_proto::telegram::{TelegramStickerKind, TelegramStickerSet};

use super::stickers::NewSticker;
use super::{Client, StickerPackRef};
use crate::error::{CoreError, CoreResult, ErrorCode};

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

impl Client {
    /// Download a Telegram pack and add it as an own pack. Video stickers are re-encoded if the
    /// system can; if that fails, such a sticker is skipped.
    pub async fn import_telegram_pack(&self, link: &str) -> CoreResult<StickerPackRef> {
        let bad = |m: &str| CoreError::api(ErrorCode::BadRequest, m);
        let name = set_name(link).ok_or_else(|| bad("this is not a sticker pack link"))?;
        let set: TelegramStickerSet = self
            .inner
            .api
            .get(&["telegram", "stickers", &name], &[])
            .await?;
        let mut add = Vec::new();
        for (i, s) in set.stickers.into_iter().enumerate() {
            let data = self
                .inner
                .api
                .download(&["telegram", "files", &s.file_id])
                .await?;
            let (ext, data) = match s.kind {
                TelegramStickerKind::Image => ("webp", data),
                TelegramStickerKind::Animated => ("tgs", data),
                TelegramStickerKind::Video => {
                    let made =
                        tokio::task::spawn_blocking(move || crate::video::sticker_webp(&data))
                            .await
                            .ok()
                            .flatten();
                    match made {
                        Some(webp) => ("webp", webp),
                        None => continue,
                    }
                }
            };
            add.push(NewSticker {
                file_name: format!("{name}-{i}.{ext}"),
                data,
                emoji: Some(s.emoji).filter(|e| !e.is_empty()),
            });
        }
        if add.is_empty() {
            return Err(bad("the pack has no stickers that can be shown"));
        }
        self.new_sticker_pack(&set.title, add).await
    }
}

#[cfg(test)]
mod tests {
    use super::set_name;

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
}
