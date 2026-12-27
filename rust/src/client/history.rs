//! What was written in a room before I came to it (spec 05 §5.3.2). A newcomer reads it only if the
//! one who invited them allowed it: the permission is signed by the inviter, comes with the invite
//! and is shown to the members, who are asked for the keys, those who are online first. Without it
//! nothing is asked for and earlier messages are not shown.

use std::collections::{HashMap, HashSet};
use std::time::Duration;

use koksha_proto::encoding::parse_ed25519;
use koksha_proto::room::{RoomEvent, RoomKind, event_type};
use koksha_proto::signing::{sign_object, verify_object};
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};

use super::Client;
use super::room_keys::encrypted;
use super::rooms::active;
use super::timeline::str_field;
use super::types::PresenceActivity;
use crate::e2ee::{
    HISTORY_GRANT_TYPE, HISTORY_REQUEST_TYPE, HISTORY_SHARE_TYPE, megolm_sender, session_of,
};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::store::now_ms;

/// Messages are read page by page: their sessions are asked for together.
const GATHER: Duration = Duration::from_millis(300);
/// How long to wait for the answer of one member before asking the next one.
const ANSWER_WAIT: Duration = Duration::from_secs(4);
/// Sessions in one request; the answer has to fit into one to-device message (64 KB).
pub(super) const SESSIONS_MAX: usize = 80;
/// Members asked about the same sessions in one run. Those who are offline answer when they return.
const PEOPLE_MAX: usize = 6;

/// The permission of a member for a newcomer to read what was written before them.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub(super) struct HistoryGrant {
    #[serde(rename = "type")]
    kind: String,
    /// The group or the server with channels (then for all its channels the inviter is in).
    room: String,
    /// The newcomer; nobody in a link to a server: it is for everyone who joins by it.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    user: Option<String>,
    /// Who allows it.
    by: String,
    /// Unix time, ms.
    at: i64,
    /// Signature of the identity key of `by`.
    #[serde(default)]
    signature: String,
}

impl HistoryGrant {
    /// How it is written in a link: the room is there already.
    pub fn in_link(&self) -> String {
        format!("{}.{}.{}", self.at, self.signature, self.by)
    }

    fn from_link(space: &str, text: &str) -> Option<Self> {
        let mut parts = text.splitn(3, '.');
        let at = parts.next()?.parse().ok()?;
        Some(Self {
            kind: HISTORY_GRANT_TYPE.into(),
            room: space.to_owned(),
            user: None,
            at,
            signature: parts.next()?.to_owned(),
            by: parts.next().filter(|b| b.contains('@'))?.to_owned(),
        })
    }

    fn is_signed_by(&self, identity_key: &str) -> bool {
        self.kind == HISTORY_GRANT_TYPE
            && parse_ed25519(identity_key)
                .is_ok_and(|key| verify_object(self, &self.signature, &key).is_ok())
    }
}

/// Where the permission given to me for a room is kept.
fn grant_key(room_id: &str) -> String {
    format!("history.grant.{room_id}")
}

#[derive(Default)]
pub(super) struct HistoryKeys {
    /// Sessions to ask about (room → sessions), while the room is being asked about.
    wanted: HashMap<String, Vec<String>>,
    /// Already asked for in this run.
    asked: HashSet<String>,
}

/// Own coming and going in a room: `(seq, whether it was a "join")`.
pub(super) struct Stays(Vec<(i64, bool)>);

impl Stays {
    /// Whether the person came to the room after `seq`. A change of the role is written as "join"
    /// too, so what matters is the last change before the event; nothing before it but something
    /// after it: most likely they came later.
    pub fn came_after(&self, seq: i64) -> bool {
        match self.0.iter().rev().find(|(at, _)| *at < seq) {
            Some((_, join)) => !join,
            None => !self.0.is_empty(),
        }
    }
}

impl Client {
    fn history_keys(&self) -> std::sync::MutexGuard<'_, HistoryKeys> {
        self.inner.history.lock().unwrap_or_else(|e| e.into_inner())
    }

    pub(super) fn stays_of(&self, room_id: &str, user: &str) -> CoreResult<Stays> {
        let events = self.inner.store.member_events(room_id)?;
        Ok(Stays(
            events
                .iter()
                .filter(|m| str_field(&m.content, "user") == Some(user))
                .map(|m| (m.seq, str_field(&m.content, "membership") == Some("join")))
                .collect(),
        ))
    }

    /// Allows a newcomer (or everyone who comes by a link) to read what was written before them.
    pub(super) fn history_grant(
        &self,
        room_id: &str,
        user: Option<&str>,
    ) -> CoreResult<HistoryGrant> {
        let mut grant = HistoryGrant {
            kind: HISTORY_GRANT_TYPE.into(),
            room: room_id.to_owned(),
            user: user.map(str::to_owned),
            by: self.inner.me.clone(),
            at: now_ms(),
            signature: String::new(),
        };
        grant.signature = sign_object(&grant, self.inner.identity_key.signing())
            .map_err(|e| CoreError::new(CoreErrorKind::Crypto, e.to_string()))?;
        Ok(grant)
    }

    pub(super) async fn send_history_grant(&self, room_id: &str, user: &str) -> CoreResult<()> {
        let grant = json!(self.history_grant(room_id, Some(user))?);
        self.inner
            .crypto
            .send_typed(HISTORY_GRANT_TYPE, user, None, &grant)
            .await?;
        Ok(())
    }

    /// The one who adds me to a group allows me to read what was written before me.
    pub(super) fn take_history_grant(&self, sender: &str, content: &Value) -> CoreResult<()> {
        match serde_json::from_value::<HistoryGrant>(content.clone()) {
            Ok(g) if g.by == sender && g.user.as_deref() == Some(self.inner.me.as_str()) => {
                self.keep_history_grant(&g)
            }
            _ => Ok(()),
        }
    }

    /// The permission from a link to a server.
    pub(super) fn take_link_grant(&self, space: &str, text: &str) -> CoreResult<()> {
        match HistoryGrant::from_link(space, text) {
            Some(g) => self.keep_history_grant(&g),
            None => Ok(()),
        }
    }

    fn keep_history_grant(&self, grant: &HistoryGrant) -> CoreResult<()> {
        let json = serde_json::to_vec(grant)
            .map_err(|e| CoreError::new(CoreErrorKind::Storage, e.to_string()))?;
        self.inner.store.kv_set(&grant_key(&grant.room), &json)?;
        self.ask_missing_history()
    }

    /// The permission I have for a room: its own one or the one of its server.
    fn my_history_grant(&self, room_id: &str) -> Option<HistoryGrant> {
        let s = &self.inner.store;
        let read = |id: &str| {
            let json = s.kv_get(&grant_key(id)).ok().flatten()?;
            serde_json::from_slice(&json).ok()
        };
        read(room_id).or_else(|| read(&s.room(room_id).ok().flatten()?.channel?.parent))
    }

    /// Whether what was written before me is being opened.
    pub(super) fn history_is_open(&self, room_id: &str) -> bool {
        self.my_history_grant(room_id).is_some()
    }

    /// Whether a member of the room may have what was written there before them.
    async fn may_read_history(
        &self,
        room_id: &str,
        user: &str,
        request: &Value,
    ) -> CoreResult<bool> {
        let grant = request.get("grant").cloned().unwrap_or_default();
        let Ok(grant) = serde_json::from_value::<HistoryGrant>(grant) else {
            return Ok(false);
        };
        let Some(room) = self.inner.store.room(room_id)? else {
            return Ok(false);
        };
        let of_server = room.channel.is_some_and(|c| c.parent == grant.room);
        let fits = match &grant.user {
            Some(u) => u == user && (of_server || grant.room == room_id),
            None => of_server,
        };
        if !fits {
            return Ok(false);
        }
        // The server says who is a member, as it does for new messages. The one who allows has to
        // be in the same channel: a private one is not opened by those who are not in it.
        let state = self.fetch_members(room_id).await?;
        let inside = |who: &str| {
            let mut all = state.members.iter();
            all.any(|m| m.user == who && active(m.membership))
        };
        if !inside(user) || !inside(&grant.by) {
            return Ok(false);
        }
        let key = match self.inner.store.known_identity(&grant.by)? {
            Some(k) => k,
            None => self.identity_key_of(&grant.by).await?,
        };
        Ok(grant.is_signed_by(&key))
    }

    /// The key of an event was not there. `true`: it was written before I came and I may read it, so
    /// the members are asked: its sender does not give such a key by themselves.
    pub(super) fn ask_history_of(&self, ev: &RoomEvent) -> bool {
        if !self.history_is_open(&ev.room_id)
            || !self
                .stays_of(&ev.room_id, &self.inner.me)
                .is_ok_and(|s| s.came_after(ev.seq))
        {
            return false;
        }
        let Some(session) = encrypted(ev).and_then(session_of) else {
            return false;
        };
        let mut h = self.history_keys();
        if !h.asked.insert(session.clone()) {
            return true;
        }
        if let Some(waiting) = h.wanted.get_mut(&ev.room_id) {
            waiting.push(session);
            return true;
        }
        h.wanted.insert(ev.room_id.clone(), vec![session]);
        drop(h);
        let (me, room) = (self.clone(), ev.room_id.clone());
        super::runtime().spawn(async move { me.ask_history(&room).await });
        true
    }

    async fn ask_history(&self, room_id: &str) {
        loop {
            tokio::time::sleep(GATHER).await;
            let part: Vec<String> = {
                let mut h = self.history_keys();
                let all = h.wanted.entry(room_id.to_owned()).or_default();
                let n = all.len().min(SESSIONS_MAX);
                if n == 0 {
                    h.wanted.remove(room_id);
                    return;
                }
                all.drain(..n).collect()
            };
            if !self.ask_members(room_id, &part).await.unwrap_or(false) {
                // Nobody was asked: again with the next message or connection.
                let mut h = self.history_keys();
                part.iter().for_each(|s| {
                    h.asked.remove(s);
                });
            }
        }
    }

    /// Asks one member after another until all the keys are here. `false`: nobody could be asked.
    async fn ask_members(&self, room_id: &str, sessions: &[String]) -> CoreResult<bool> {
        let Some(grant) = self.my_history_grant(room_id) else {
            return Ok(true);
        };
        let state = self.fetch_members(room_id).await?;
        let mut people: Vec<_> = state
            .members
            .into_iter()
            .filter(|m| m.user != self.inner.me && active(m.membership))
            .map(|m| (self.is_online(&m.user), m.role, m.user))
            .collect();
        people.sort_by_key(|(online, role, _)| std::cmp::Reverse((*online, *role)));
        let mut asked = false;
        for (online, _, user) in people.into_iter().take(PEOPLE_MAX) {
            let left: Vec<&String> = sessions
                .iter()
                .filter(|s| {
                    let waiting = self.inner.store.waiting_for(s);
                    waiting.is_ok_and(|w| !w.is_empty())
                })
                .collect();
            if left.is_empty() {
                return Ok(true);
            }
            let request = json!({ "room_id": room_id, "sessions": left, "grant": grant });
            let sent = self
                .inner
                .crypto
                .send_typed(HISTORY_REQUEST_TYPE, &user, None, &request)
                .await;
            if sent.is_ok_and(|to| !to.is_empty()) {
                asked = true;
                if online {
                    tokio::time::sleep(ANSWER_WAIT).await;
                }
            }
        }
        Ok(asked)
    }

    fn is_online(&self, user: &str) -> bool {
        self.presence_of(user)
            .is_some_and(|p| p.activity != PresenceActivity::Offline)
    }

    /// Someone who came to a room later asks for its keys.
    pub(super) async fn answer_history_request(
        &self,
        sender: &str,
        sender_device: &str,
        request: &Value,
    ) -> CoreResult<()> {
        let room_id = str_field(request, "room_id").unwrap_or_default();
        if !self.may_read_history(room_id, sender, request).await? {
            return Ok(());
        }
        let wanted = request.get("sessions").and_then(Value::as_array);
        let mut keys = Vec::new();
        for s in wanted.into_iter().flatten().take(SESSIONS_MAX) {
            let Some(session) = s.as_str() else { continue };
            if let Some(key) = self.inner.crypto.export_session(session, room_id)? {
                keys.push(json!({ "session_id": session, "session_key": key }));
            }
        }
        if keys.is_empty() {
            return Ok(());
        }
        self.inner
            .crypto
            .send_typed(
                HISTORY_SHARE_TYPE,
                sender,
                Some(sender_device),
                &json!({ "room_id": room_id, "keys": keys }),
            )
            .await?;
        Ok(())
    }

    /// Keys of a room from another member. Whose they are is taken from the messages that wait
    /// for them, not from the one who gives them: a key opens only what it has signed.
    pub(super) fn take_history(&self, content: &Value) -> CoreResult<()> {
        let room_id = str_field(content, "room_id").unwrap_or_default();
        if !self.history_is_open(room_id) {
            return Ok(());
        }
        let mut opened = Vec::new();
        let keys = content.get("keys").and_then(Value::as_array);
        for k in keys.into_iter().flatten().take(SESSIONS_MAX) {
            let (Some(session), Some(key)) =
                (str_field(k, "session_id"), str_field(k, "session_key"))
            else {
                continue;
            };
            let waiting = self.inner.store.waiting_for(session)?;
            let Some(ev) = waiting
                .iter()
                .map(|w| &w.event)
                .find(|e| e.room_id == room_id)
            else {
                continue;
            };
            let Some((_, device)) = encrypted(ev).and_then(megolm_sender) else {
                continue;
            };
            // A damaged key does not spoil the others.
            let taken = self
                .inner
                .crypto
                .import_session(room_id, session, &ev.sender, &device, key);
            if taken.unwrap_or(false) {
                opened.push(session.to_owned());
            }
        }
        if !opened.is_empty() {
            self.retry_decrypt(&opened)?;
            self.backup_soon();
        }
        Ok(())
    }

    /// Asks again for what is still closed since the last run.
    pub(super) fn ask_missing_history(&self) -> CoreResult<()> {
        for room in self.inner.store.rooms()? {
            if matches!(room.kind, RoomKind::Group | RoomKind::Channel)
                && self.history_is_open(&room.room_id)
            {
                for ev in self.inner.store.waiting_in(&room.room_id)? {
                    self.ask_history_of(&ev);
                }
            }
        }
        Ok(())
    }

    /// Whether an event is not shown yet (or ever): it was written before I came and is closed.
    pub(super) fn is_closed(stays: &Stays, kind: &str, body: Option<&Value>, seq: i64) -> bool {
        kind == event_type::MESSAGE && body.is_none() && stays.came_after(seq)
    }

    /// Whether a message was written before I came and I have not got its key.
    pub(super) fn is_earlier(&self, event_id: &str) -> bool {
        let row = self.inner.store.event_place(event_id).ok().flatten();
        row.is_none_or(|(room_id, seq, open)| {
            !open
                && self
                    .stays_of(&room_id, &self.inner.me)
                    .is_ok_and(|s| s.came_after(seq))
        })
    }
}

#[cfg(test)]
mod tests {
    use super::{HistoryGrant, Stays};

    #[test]
    fn grant_in_a_link() {
        let g = HistoryGrant::from_link("!s@a.org", "15.si-g_.anna@chat.a.org").expect("grant");
        assert_eq!((g.at, g.signature.as_str()), (15, "si-g_"));
        assert_eq!(
            (g.by.as_str(), g.user.as_deref()),
            ("anna@chat.a.org", None)
        );
        assert_eq!(g.in_link(), "15.si-g_.anna@chat.a.org");
        for bad in ["", "x.y.z@a", "15.sig", "15.sig.anna"] {
            assert!(HistoryGrant::from_link("!s@a.org", bad).is_none(), "{bad}");
        }
    }

    #[test]
    fn what_was_written_before_coming() {
        let came = Stays(vec![(10, true), (20, true)]);
        assert!(came.came_after(5));
        assert!(!came.came_after(15) && !came.came_after(25));
        let returned = Stays(vec![(3, true), (10, false), (20, true)]);
        assert!(!returned.came_after(5));
        assert!(returned.came_after(15));
        assert!(returned.came_after(1));
        // The members were not seen coming: a chat from its first day.
        assert!(!Stays(vec![]).came_after(1));
    }
}
