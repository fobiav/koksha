//! Status, "online" and read receipts (spec 03 §3.8).
//!
//! The "online" state of others comes in the stream (`presence`) and on the `POST /presence`
//! request at every connection; kept in memory only. Own visibility settings are open fields of
//! `prefs`, next to `enc`.

use std::collections::{BTreeSet, HashMap};
use std::sync::MutexGuard;
use std::sync::atomic::Ordering;

use koksha_proto::account::MeResponse;
use koksha_proto::contacts::ContactsResponse;
use koksha_proto::event::ClientMessage;
use koksha_proto::presence::{
    Activity, PRESENCE_QUERY_MAX, Presence, PresenceQuery, PresenceResponse, ShowOnline, Status,
};
use koksha_proto::room::RoomKind;
use serde_json::Value;

use super::types::{PresenceActivity, PresenceInfo, PrivacySettings, ShowOnlineTo, UserStatus};
use super::{Client, ClientUpdate, UpdateKind};
use crate::error::CoreResult;
use crate::net::Method;
use crate::store::now_ms;

impl From<Status> for UserStatus {
    fn from(s: Status) -> Self {
        match s {
            Status::Online => Self::Online,
            Status::Busy => Self::Busy,
            Status::Dnd => Self::Dnd,
            Status::Invisible => Self::Invisible,
        }
    }
}

impl From<UserStatus> for Status {
    fn from(s: UserStatus) -> Self {
        match s {
            UserStatus::Online => Self::Online,
            UserStatus::Busy => Self::Busy,
            UserStatus::Dnd => Self::Dnd,
            UserStatus::Invisible => Self::Invisible,
        }
    }
}

fn show_str(s: ShowOnlineTo) -> &'static str {
    match s {
        ShowOnlineTo::All => "all",
        ShowOnlineTo::Contacts => "contacts",
        ShowOnlineTo::Nobody => "none",
    }
}

fn info(p: &Presence) -> PresenceInfo {
    PresenceInfo {
        user: p.user.clone(),
        activity: match p.activity {
            Activity::Online => PresenceActivity::Online,
            Activity::Idle => PresenceActivity::Idle,
            Activity::Offline => PresenceActivity::Offline,
        },
        status: p.status.map(Into::into),
        last_seen: p.last_seen,
        phone: p.phone,
    }
}

/// Open `prefs` fields about visibility.
pub(super) fn privacy_from(prefs: &Value) -> PrivacySettings {
    let text = |k: &str| prefs.get(k).and_then(Value::as_str);
    PrivacySettings {
        status: text("status")
            .and_then(Status::parse)
            .unwrap_or_default()
            .into(),
        status_until: prefs.get("status_until").and_then(Value::as_i64),
        show_online: match text("show_online").and_then(ShowOnline::parse) {
            Some(ShowOnline::Contacts) => ShowOnlineTo::Contacts,
            Some(ShowOnline::None) => ShowOnlineTo::Nobody,
            _ => ShowOnlineTo::All,
        },
        show_online_allow: prefs
            .get("show_online_allow")
            .and_then(Value::as_array)
            .map(|a| {
                a.iter()
                    .filter_map(Value::as_str)
                    .map(str::to_owned)
                    .collect()
            })
            .unwrap_or_default(),
        receipts: prefs
            .get("receipts")
            .and_then(Value::as_bool)
            .unwrap_or(true),
    }
}

/// "Online" state of other people.
#[derive(Default)]
pub(super) struct Known {
    /// How many times it was told.
    news: u64,
    /// Address → the number of the news and the state.
    people: HashMap<String, (u64, Presence)>,
}

impl Client {
    /// How a person is seen now; `None` if not known yet.
    pub fn presence_of(&self, user: &str) -> Option<PresenceInfo> {
        self.known_presence().people.get(user).map(|(_, p)| info(p))
    }

    fn known_presence(&self) -> MutexGuard<'_, Known> {
        self.inner
            .presence
            .lock()
            .unwrap_or_else(|e| e.into_inner())
    }

    /// News from the stream.
    pub(super) fn set_presence(&self, list: Vec<Presence>) {
        self.keep_presence(list, u64::MAX);
    }

    /// `asked`: number of the news at which the server was asked. What the stream has told about
    /// a person since then is fresher than the answer.
    fn keep_presence(&self, mut list: Vec<Presence>, asked: u64) {
        if list.is_empty() {
            return;
        }
        {
            let mut known = self.known_presence();
            known.news += 1;
            let news = known.news;
            list.retain(|p| known.people.get(&p.user).is_none_or(|(n, _)| *n <= asked));
            for p in &list {
                known.people.insert(p.user.clone(), (news, p.clone()));
            }
        }
        let users = list.into_iter().map(|p| p.user).collect();
        self.emit(ClientUpdate {
            users,
            ..ClientUpdate::of(UpdateKind::Presence)
        });
    }

    /// Ask for the "online" state of people: contacts and direct chat partners (after connecting).
    pub async fn refresh_presence(&self) -> CoreResult<()> {
        let contacts: ContactsResponse = self.inner.api.get(&["contacts"], &[]).await?;
        let mut users: BTreeSet<String> = contacts.contacts.into_iter().map(|c| c.user).collect();
        for room in self.inner.store.rooms()? {
            if room.kind == RoomKind::Dm
                && let Some(p) = room.peer
            {
                users.insert(p);
            }
        }
        self.ask_presence(users).await
    }

    /// Ask for the "online" state of these people (common rooms or contacts).
    pub(super) async fn ask_presence(&self, mut users: BTreeSet<String>) -> CoreResult<()> {
        users.remove(&self.inner.me);
        let users: Vec<String> = users.into_iter().collect();
        for chunk in users.chunks(PRESENCE_QUERY_MAX) {
            let asked = self.known_presence().news;
            let r: PresenceResponse = self
                .inner
                .api
                .send(
                    Method::POST,
                    &["presence"],
                    &PresenceQuery {
                        users: chunk.to_vec(),
                    },
                )
                .await?;
            self.keep_presence(r.presence, asked);
        }
        Ok(())
    }

    /// The device has been idle for long ("sleeping") or the person is back. Remembered and
    /// repeated after reconnecting.
    pub fn set_idle(&self, idle: bool) {
        *self.inner.idle.lock().unwrap_or_else(|e| e.into_inner()) = idle;
        self.send_ws(self.device());
    }

    /// The app is closed or in the background of a phone (`true`): messages and calls still come,
    /// but the person is not online.
    pub fn set_away(&self, away: bool) {
        if self.inner.away.swap(away, Ordering::Relaxed) != away {
            self.send_ws(self.device());
            if !away {
                self.check_connection();
            }
        }
    }

    pub(super) fn away(&self) -> bool {
        self.inner.away.load(Ordering::Relaxed)
    }

    /// What to tell the server about this device. A server that does not know `away` shows a
    /// closed app as "sleeping".
    pub(super) fn device(&self) -> ClientMessage {
        let away = self.away();
        ClientMessage::Presence {
            idle: away || self.idle(),
            away,
        }
    }

    pub(super) fn idle(&self) -> bool {
        *self.inner.idle.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Own visibility settings (the last known).
    pub fn privacy(&self) -> PrivacySettings {
        self.inner
            .privacy
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .clone()
    }

    pub(super) fn keep_privacy(&self, prefs: &Value) {
        let p = privacy_from(prefs);
        let changed = {
            let mut cur = self.inner.privacy.lock().unwrap_or_else(|e| e.into_inner());
            let changed = *cur != p;
            *cur = p;
            changed
        };
        if changed {
            self.emit(ClientUpdate::of(UpdateKind::Privacy));
        }
    }

    /// Save visibility settings (other `prefs` fields are not touched).
    pub async fn set_privacy(&self, p: PrivacySettings) -> CoreResult<()> {
        let _guard = self.inner.prefs_write.lock().await;
        let me: MeResponse = self.inner.api.get(&["me"], &[]).await?;
        let mut all = match me.prefs {
            Value::Object(m) => m,
            _ => serde_json::Map::new(),
        };
        all.insert(
            "status".into(),
            Status::from(p.status).as_str().to_owned().into(),
        );
        match p.status_until {
            Some(until) => all.insert("status_until".into(), until.into()),
            None => all.remove("status_until"),
        };
        all.insert("show_online".into(), show_str(p.show_online).into());
        all.insert(
            "show_online_allow".into(),
            Value::Array(
                p.show_online_allow
                    .iter()
                    .map(|a| Value::String(a.trim().to_ascii_lowercase()))
                    .collect(),
            ),
        );
        all.insert("receipts".into(), p.receipts.into());
        let all = Value::Object(all);
        self.inner
            .api
            .call(Method::PUT, &["me", "prefs"], Some(&all))
            .await?;
        self.keep_privacy(&all);
        Ok(())
    }

    /// "Do not disturb": notifications are not shown.
    pub(super) fn do_not_disturb(&self) -> bool {
        let p = self.privacy();
        p.status == UserStatus::Dnd && p.status_until.is_none_or(|t| t > now_ms())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn privacy_defaults_and_values() {
        let p = privacy_from(&serde_json::json!({"discoverable": true}));
        assert_eq!(p.status, UserStatus::Online);
        assert_eq!(p.status_until, None);
        assert_eq!(p.show_online, ShowOnlineTo::All);
        assert!(p.receipts);
        let p = privacy_from(&serde_json::json!({
            "status": "dnd", "show_online": "none", "show_online_allow": ["a@b"], "receipts": false,
            "status_until": 1_800_000_000_000_i64
        }));
        assert_eq!(p.status, UserStatus::Dnd);
        assert_eq!(p.status_until, Some(1_800_000_000_000));
        assert_eq!(p.show_online, ShowOnlineTo::Nobody);
        assert_eq!(p.show_online_allow, vec!["a@b".to_owned()]);
        assert!(!p.receipts);
    }
}
