//! Personal chat settings shared by all devices of the account (spec 03 §3.1.1): pinned and muted
//! chats, "unread" marks, nicknames and notes about people. Stored on the server encrypted in
//! `prefs.enc`; a copy lies in the local database to work without a network.

use std::collections::BTreeMap;

use koksha_proto::account::MeResponse;
use koksha_proto::encoding::{b64_decode, b64_encode};
use koksha_proto::room::RoomKind;
use serde::{Deserialize, Serialize};
use serde_json::Value;

use super::{Client, ClientUpdate, UpdateKind};
use crate::crypto::aead;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::Method;
use crate::store::now_ms;

const LOCAL: &str = "prefs.client";
/// The longest nickname and note (characters).
const ALIAS_MAX: usize = 64;
const NOTE_MAX: usize = 1000;
const DISMISSED_MAX: u32 = 1500;
/// Set while messages deleted for me are not on the server yet.
const DISMISSED_UNSENT: &str = "prefs.dismissed.unsent";

/// Content of `prefs.enc`. Unknown fields are kept as they are.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub(super) struct ChatPrefs {
    #[serde(default)]
    pub pinned: Vec<String>,
    /// "Saved messages" are at the top unless the person has unpinned them.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub saved_unpinned: bool,
    /// Muted until this time (ms); `0` means forever.
    #[serde(default)]
    pub muted: BTreeMap<String, i64>,
    #[serde(default)]
    pub unread: Vec<String>,
    /// Rooms where mentions of me do not notify.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub mentions_quiet: Vec<String>,
    /// The same for calls to everybody.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub group_mentions_quiet: Vec<String>,
    #[serde(default)]
    pub aliases: BTreeMap<String, String>,
    #[serde(default)]
    pub notes: BTreeMap<String, String>,
    /// I do not allow recording calls with me (participants learn this over the call data channel,
    /// spec 07 §7.8).
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub no_rec: bool,
    /// Messages deleted only for me, the latest [`DISMISSED_MAX`] by the order of deletion. Each
    /// device remembers all it has ever learned (`dismissed` in the local database).
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub dismissed: Vec<String>,
    /// Reports marked as solved (spec 03 §3.2.1), the latest at the end.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub reports_solved: Vec<String>,
    /// Reports between waiting and solved: `working`, `checking`, `postponed` by the event id.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    pub reports_state: BTreeMap<String, String>,
    /// When the newest report I have seen in the list was sent.
    #[serde(default)]
    pub reports_seen: i64,
    #[serde(flatten)]
    pub extra: BTreeMap<String, Value>,
}

impl ChatPrefs {
    pub fn is_muted(&self, room_id: &str, now: i64) -> bool {
        self.muted
            .get(room_id)
            .is_some_and(|&until| until == 0 || until > now)
    }
}

/// Nickname and note about a person.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PersonNote {
    pub address: String,
    pub alias: Option<String>,
    pub note: Option<String>,
}

fn crypto_err(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Crypto, e.to_string())
}

fn trimmed(v: Option<String>, max: usize) -> Option<String> {
    v.map(|s| s.trim().chars().take(max).collect::<String>())
        .filter(|s| !s.is_empty())
}

impl Client {
    /// Current settings (from the local copy).
    pub(super) fn chat_prefs(&self) -> ChatPrefs {
        self.inner
            .prefs
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .clone()
    }

    pub(super) fn load_local_prefs(&self) {
        let local = self
            .inner
            .store
            .kv_get(LOCAL)
            .ok()
            .flatten()
            .and_then(|v| serde_json::from_slice(&v).ok());
        if let Some(p) = local {
            *self.inner.prefs.lock().unwrap_or_else(|e| e.into_inner()) = p;
        }
    }

    fn keep(&self, p: ChatPrefs) -> CoreResult<()> {
        for (room, id) in self.inner.store.dismiss(&p.dismissed)? {
            self.message_deleted(&room, &id);
        }
        let bytes = serde_json::to_vec(&p).map_err(crypto_err)?;
        self.inner.store.kv_set(LOCAL, &bytes)?;
        *self.inner.prefs.lock().unwrap_or_else(|e| e.into_inner()) = p;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        self.emit(ClientUpdate::of(UpdateKind::Contacts));
        Ok(())
    }

    fn open_enc(&self, prefs: &Value) -> Option<ChatPrefs> {
        let enc = prefs.get("enc")?.as_str()?;
        let bytes = b64_decode(enc).ok()?;
        let plain = aead::open(&self.inner.prefs_key, &bytes).ok()?;
        serde_json::from_slice(&plain).ok()
    }

    /// Read the settings from the server again (at startup and on the `prefs` event).
    pub async fn refresh_prefs(&self) -> CoreResult<()> {
        let me: MeResponse = self.inner.api.get(&["me"], &[]).await?;
        self.keep_privacy(&me.prefs);
        // Not saved yet (or not decrypted): the local copy stays.
        if let Some(p) = self.open_enc(&me.prefs) {
            self.keep(p)?;
            self.emit(ClientUpdate::of(UpdateKind::ClientPrefs));
        }
        if self.inner.store.kv_get(DISMISSED_UNSENT)?.is_some() {
            self.send_dismissed().await?;
        }
        Ok(())
    }

    /// Delete messages only for me: they disappear on all own devices, others keep them. Works
    /// without a network, the server learns at the next connection.
    pub async fn dismiss_messages(&self, event_ids: Vec<String>) -> CoreResult<()> {
        let store = &self.inner.store;
        for (room, id) in store.dismiss(&event_ids)? {
            self.message_deleted(&room, &id);
        }
        store.kv_set(DISMISSED_UNSENT, b"1")?;
        // Without a network the mark stays, and `refresh_prefs` sends them later.
        let _ = self.send_dismissed().await;
        Ok(())
    }

    async fn send_dismissed(&self) -> CoreResult<()> {
        self.update_prefs(|_| {}).await?;
        self.inner.store.kv_delete(DISMISSED_UNSENT)
    }

    /// Change settings and save them on the server. Other `prefs` fields (for example
    /// `discoverable`) are not touched.
    pub(super) async fn update_prefs(&self, change: impl FnOnce(&mut ChatPrefs)) -> CoreResult<()> {
        let _guard = self.inner.prefs_write.lock().await;
        let me: MeResponse = self.inner.api.get(&["me"], &[]).await?;
        let mut p = self
            .open_enc(&me.prefs)
            .unwrap_or_else(|| self.chat_prefs());
        change(&mut p);
        self.inner.store.dismiss(&p.dismissed)?;
        p.dismissed = self.inner.store.dismissed(DISMISSED_MAX)?;
        let plain = serde_json::to_vec(&p).map_err(crypto_err)?;
        let mut all = match me.prefs {
            Value::Object(m) => m,
            _ => serde_json::Map::new(),
        };
        all.insert(
            "enc".into(),
            Value::String(b64_encode(&aead::seal(&self.inner.prefs_key, &plain))),
        );
        self.inner
            .api
            .call(Method::PUT, &["me", "prefs"], Some(&Value::Object(all)))
            .await?;
        self.keep(p)
    }

    /// Whether I forbid recording calls with me.
    pub fn no_rec(&self) -> bool {
        self.chat_prefs().no_rec
    }

    /// Forbid or allow recording calls with me.
    pub async fn set_no_rec(&self, on: bool) -> CoreResult<()> {
        self.update_prefs(|p| p.no_rec = on).await
    }

    /// A personal app setting shared by own devices (JSON or text): recent stickers, own gender and
    /// so on. Only the interface knows its meaning.
    pub fn client_pref(&self, key: &str) -> Option<String> {
        self.chat_prefs()
            .extra
            .get(&format!("app.{key}"))
            .and_then(Value::as_str)
            .map(str::to_owned)
    }

    /// Change a personal app setting (`None` removes it).
    pub async fn set_client_pref(&self, key: &str, value: Option<String>) -> CoreResult<()> {
        let key = format!("app.{key}");
        self.update_prefs(|p| {
            match value {
                Some(v) => p.extra.insert(key, Value::String(v)),
                None => p.extra.remove(&key),
            };
        })
        .await?;
        self.emit(ClientUpdate::of(UpdateKind::ClientPrefs));
        Ok(())
    }

    /// An entry of this device only in the encrypted account database (drafts).
    pub fn local_value(&self, key: &str) -> CoreResult<Option<String>> {
        Ok(self
            .inner
            .store
            .kv_get(&format!("ui.{key}"))?
            .and_then(|b| String::from_utf8(b).ok())
            .filter(|s| !s.is_empty()))
    }

    pub fn set_local_value(&self, key: &str, value: &str) -> CoreResult<()> {
        self.inner
            .store
            .kv_set(&format!("ui.{key}"), value.as_bytes())
    }

    /// Pin a chat at the top of the list or unpin it.
    pub async fn set_pinned(&self, room_id: &str, on: bool) -> CoreResult<()> {
        let saved = self
            .inner
            .store
            .room(room_id)?
            .is_some_and(|r| r.kind == RoomKind::Saved);
        self.update_prefs(|p| {
            if saved {
                p.saved_unpinned = !on;
                return;
            }
            p.pinned.retain(|r| r != room_id);
            if on {
                p.pinned.push(room_id.to_owned());
            }
        })
        .await
    }

    /// Mute a chat: `until` is until when (ms), `Some(0)` forever, `None` notifies again.
    pub async fn set_muted(&self, room_id: &str, until: Option<i64>) -> CoreResult<()> {
        self.update_prefs(|p| match until {
            Some(t) => {
                p.muted.insert(room_id.to_owned(), t);
            }
            None => {
                p.muted.remove(room_id);
            }
        })
        .await
    }

    /// Mark a chat unread (removed when the chat is read).
    pub async fn set_marked_unread(&self, room_id: &str, on: bool) -> CoreResult<()> {
        self.update_prefs(|p| {
            p.unread.retain(|r| r != room_id);
            if on {
                p.unread.push(room_id.to_owned());
            }
        })
        .await
    }

    /// A person's nickname (only you see it); `None` or empty removes it.
    pub async fn set_alias(&self, address: &str, alias: Option<String>) -> CoreResult<()> {
        let alias = trimmed(alias, ALIAS_MAX);
        self.update_prefs(|p| match alias {
            Some(a) => {
                p.aliases.insert(address.to_owned(), a);
            }
            None => {
                p.aliases.remove(address);
            }
        })
        .await
    }

    /// A note about a person (only you see it); `None` or empty removes it.
    pub async fn set_note(&self, address: &str, note: Option<String>) -> CoreResult<()> {
        let note = trimmed(note, NOTE_MAX);
        self.update_prefs(|p| match note {
            Some(n) => {
                p.notes.insert(address.to_owned(), n);
            }
            None => {
                p.notes.remove(address);
            }
        })
        .await
    }

    pub fn person_note(&self, address: &str) -> PersonNote {
        let p = self.chat_prefs();
        PersonNote {
            address: address.to_owned(),
            alias: p.aliases.get(address).cloned(),
            note: p.notes.get(address).cloned(),
        }
    }

    pub(super) fn alias_of(&self, address: &str) -> Option<String> {
        self.inner
            .prefs
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .aliases
            .get(address)
            .cloned()
    }

    /// Whether notifications of a room are off; for a channel, also of its whole server.
    pub(super) fn room_muted(&self, room_id: &str) -> bool {
        let room = self.inner.store.room(room_id).ok().flatten();
        let parent = room.and_then(|r| r.channel).map(|c| c.parent);
        let prefs = self.inner.prefs.lock().unwrap_or_else(|e| e.into_inner());
        let now = now_ms();
        prefs.is_muted(room_id, now) || parent.is_some_and(|p| prefs.is_muted(&p, now))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn unknown_fields_survive_and_mute_expires() {
        let raw = r#"{"pinned":["!a"],"muted":{"!b":0,"!c":100},"theme":"night"}"#;
        let p: ChatPrefs = serde_json::from_str(raw).expect("json");
        assert!(p.is_muted("!b", 1_000_000));
        assert!(p.is_muted("!c", 50) && !p.is_muted("!c", 150));
        let back = serde_json::to_value(&p).expect("json");
        assert_eq!(back["theme"], "night");
    }
}
