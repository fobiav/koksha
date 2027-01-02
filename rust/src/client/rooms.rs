//! Rooms: the chat list, creating direct chats, groups and "Saved messages", members.

use koksha_proto::room::{
    CreateRoomRequest, Membership, PatchRoomRequest, Role, RoomKind, RoomState, RoomSummary,
};

use super::timeline::{has_attachments, is_disappearing, is_sticker, message_text};
use super::{
    Client, ClientUpdate, CommonRoom, ItemKind, LastMessage, MemberItem, RoomItem, UpdateKind,
};
use crate::error::CoreResult;
use crate::net::Method;
use crate::store::{TimelineRow, visible};

pub(super) fn active(m: Membership) -> bool {
    matches!(m, Membership::Join | Membership::Invite)
}

/// How fresh the saved list of members of a room is. Requests and changes are numbered in the order
/// they happen.
#[derive(Default)]
pub(super) struct MembersAge {
    last: u64,
    /// The last change of the members.
    changed: u64,
    /// The request whose answer is saved.
    saved: u64,
}

impl MembersAge {
    /// A request goes out; its number.
    fn ask(&mut self) -> u64 {
        self.last += 1;
        self.last
    }

    fn change(&mut self) {
        self.changed = self.ask();
    }

    /// The answer to a request has come: whether to save it.
    fn answer(&mut self, request: u64) -> bool {
        let newer = request > self.saved;
        self.saved = self.saved.max(request);
        newer
    }

    fn fresh(&self) -> bool {
        self.saved >= self.changed
    }
}

impl Client {
    /// The chat list: pinned first in pinning order, then by last activity. Servers with channels
    /// and channels themselves are not here, they are in [`Client::spaces`].
    pub fn rooms(&self) -> CoreResult<Vec<RoomItem>> {
        let prefs = self.chat_prefs();
        let mut rooms: Vec<RoomItem> = self
            .inner
            .store
            .rooms()?
            .into_iter()
            .filter(|r| !matches!(r.kind, RoomKind::Space | RoomKind::Channel))
            .map(|r| self.room_item(r))
            .collect();
        // Ordered by visible events: an edit of an old message does not raise the chat.
        rooms.sort_by_key(|r| std::cmp::Reverse(r.last.as_ref().map_or(0, |l| l.ts)));
        rooms.sort_by_key(|r| {
            if r.kind == RoomKind::Saved {
                return if prefs.saved_unpinned { usize::MAX } else { 0 };
            }
            prefs
                .pinned
                .iter()
                .position(|p| *p == r.room_id)
                .map_or(usize::MAX, |i| i + 1)
        });
        Ok(rooms)
    }

    pub fn room(&self, room_id: &str) -> CoreResult<Option<RoomItem>> {
        Ok(self.inner.store.room(room_id)?.map(|r| self.room_item(r)))
    }

    pub(super) fn room_item(&self, r: RoomSummary) -> RoomItem {
        // Before the title: a deletion in between would leave the old name on a deleted chat.
        let peer_deleted = r.peer.as_deref().is_some_and(|p| self.is_deleted(p));
        let title = match r.kind {
            RoomKind::Saved => String::new(),
            RoomKind::Dm => r
                .peer
                .as_deref()
                .map(|p| self.display_name(p))
                .unwrap_or_default(),
            RoomKind::Group | RoomKind::Space | RoomKind::Channel => {
                r.name.clone().unwrap_or_default()
            }
        };
        let last = self.last_message(&r);
        // The server makes a direct chat for both as soon as one of them opens it.
        let untouched = r.last_event.as_ref().is_none_or(|e| {
            e.kind == koksha_proto::room::event_type::MEMBER
                || self.inner.store.is_report(&e.event_id).unwrap_or(false)
        });
        let reports = self
            .inner
            .store
            .reports_after(&r.room_id, r.read_seq)
            .unwrap_or(0);
        let mentioned = r.unread > 0
            && self
                .inner
                .store
                .mentioned_after(&r.room_id, r.read_seq)
                .unwrap_or(false);
        let unused = r.kind == RoomKind::Dm && last.is_none() && (untouched || peer_deleted);
        let prefs = self.chat_prefs();
        RoomItem {
            kind: r.kind,
            title,
            peer_deleted,
            unused,
            peer: r.peer,
            member_count: r.member_count,
            unread: r.unread.saturating_sub(reports),
            my_role: r.my_role,
            last,
            pinned: if r.kind == RoomKind::Saved {
                !prefs.saved_unpinned
            } else {
                prefs.pinned.contains(&r.room_id)
            },
            archived: self.inner.store.is_archived(&r.room_id),
            muted: prefs.is_muted(&r.room_id, crate::store::now_ms()),
            mentioned,
            mentions_quiet: prefs.mentions_quiet.contains(&r.room_id),
            group_mentions_quiet: prefs.group_mentions_quiet.contains(&r.room_id),
            marked_unread: prefs.unread.contains(&r.room_id),
            avatar: r.avatar,
            can_invite: r.can_invite,
            // A server older than 0.1.6 does not report the right: admins always have it.
            can_create_channels: r.can_create_channels
                || (r.kind == RoomKind::Space && r.my_role >= Role::Admin),
            proposals: r.proposals,
            channel: r.channel,
            room_id: r.room_id,
        }
    }

    /// The last line of a chat for the list: edits, reactions and other service events are not
    /// shown by themselves.
    fn last_message(&self, r: &RoomSummary) -> Option<LastMessage> {
        let store = &self.inner.store;
        let members = r.kind.is_shared();
        let local = store.last_visible(&r.room_id, members).ok().flatten();
        // A fresh event may not have reached the database yet.
        let newest = r
            .last_event
            .as_ref()
            .filter(|e| !e.redacted && visible(&e.kind, members))
            .filter(|e| local.as_ref().is_none_or(|l| l.seq < e.seq))
            .filter(|e| !store.is_dismissed(&e.event_id).unwrap_or(false))
            .filter(|e| !store.is_report(&e.event_id).unwrap_or(false));
        let row = match newest {
            Some(e) => TimelineRow {
                event_id: e.event_id.clone(),
                seq: e.seq,
                sender: e.sender.clone(),
                kind: e.kind.clone(),
                origin_ts: e.origin_ts,
                raw: e.clone(),
                body: None,
                redacted: e.redacted,
                edited: false,
                reactions: Vec::new(),
            },
            None => local?,
        };
        let item = self.item(&row);
        let body = row.body.as_ref().filter(|_| !row.redacted);
        let mine = row.sender == self.inner.me;
        Some(LastMessage {
            sender_name: item.sender_name.clone(),
            ts: row.origin_ts,
            text: body.and_then(message_text),
            kind: item.kind,
            has_attachments: body.is_some_and(has_attachments),
            disappearing: body.is_some_and(is_disappearing),
            sticker: body.is_some_and(is_sticker),
            mine,
            read: mine && row.seq <= r.others_read_seq,
            service: matches!(
                item.kind,
                ItemKind::Member | ItemKind::RoomName | ItemKind::RoomAvatar | ItemKind::Call
            )
            .then_some(item),
            sender: row.sender,
        })
    }

    pub(super) async fn create(&self, req: CreateRoomRequest) -> CoreResult<String> {
        let room: RoomSummary = self.inner.api.send(Method::POST, &["rooms"], &req).await?;
        self.inner.store.put_room(&room)?;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        Ok(room.room_id)
    }

    /// A direct chat (existing or new). Returns the room id.
    pub async fn open_dm(&self, address: &str) -> CoreResult<String> {
        self.create(CreateRoomRequest {
            kind: RoomKind::Dm,
            members: vec![address.to_owned()],
            name: None,
            parent: None,
            voice: false,
            private: false,
        })
        .await
    }

    pub async fn create_group(&self, name: &str, members: Vec<String>) -> CoreResult<String> {
        self.create(CreateRoomRequest {
            kind: RoomKind::Group,
            members,
            name: Some(name.trim().to_owned()),
            parent: None,
            voice: false,
            private: false,
        })
        .await
    }

    /// "Saved messages": a room only for oneself.
    pub async fn saved_room(&self) -> CoreResult<String> {
        self.create(CreateRoomRequest {
            kind: RoomKind::Saved,
            members: Vec::new(),
            name: None,
            parent: None,
            voice: false,
            private: false,
        })
        .await
    }

    pub async fn rename_group(&self, room_id: &str, name: &str) -> CoreResult<()> {
        let req = PatchRoomRequest {
            name: Some(name.trim().to_owned()),
            ..PatchRoomRequest::default()
        };
        let _: RoomSummary = self
            .inner
            .api
            .send(Method::PATCH, &["rooms", room_id], &req)
            .await?;
        Ok(())
    }

    /// Reads the members from the server. When people join one after another, several requests are
    /// on their way at once and an earlier answer may come last: it must not replace a newer list.
    pub(super) async fn fetch_members(&self, room_id: &str) -> CoreResult<RoomState> {
        let request = self.with_members(room_id, MembersAge::ask);
        let state: RoomState = self.inner.api.get(&["rooms", room_id], &[]).await?;
        self.with_members(room_id, |age| {
            if age.answer(request) {
                self.inner.store.put_members(&state)
            } else {
                Ok(())
            }
        })?;
        self.fetch_missing_profiles(state.members.iter().map(|m| m.user.clone()).collect());
        Ok(state)
    }

    fn with_members<T>(&self, room_id: &str, f: impl FnOnce(&mut MembersAge) -> T) -> T {
        let mut all = self.inner.members.lock().unwrap_or_else(|e| e.into_inner());
        f(all.entry(room_id.to_owned()).or_default())
    }

    /// The members have changed: the saved list is no longer good for encrypting.
    pub(super) fn refresh_members_soon(&self, room_id: &str) {
        self.with_members(room_id, MembersAge::change);
        let me = self.clone();
        let room_id = room_id.to_owned();
        super::runtime().spawn(async move {
            if me.fetch_members(&room_id).await.is_ok() {
                me.emit(ClientUpdate::of(UpdateKind::Rooms));
            }
        });
    }

    /// Groups and servers in common with a person (by members: from the cache or, where it is
    /// missing, from the server). Direct chats, "Saved messages" and channels do not count.
    pub async fn common_rooms(&self, address: &str) -> CoreResult<Vec<CommonRoom>> {
        let mut out = Vec::new();
        for r in self.inner.store.rooms()? {
            if !matches!(r.kind, RoomKind::Group | RoomKind::Space) {
                continue;
            }
            let state = match self.inner.store.members(&r.room_id)? {
                Some(s) => s,
                None => match self.fetch_members(&r.room_id).await {
                    Ok(s) => s,
                    Err(_) => continue,
                },
            };
            let with = state
                .members
                .iter()
                .any(|m| m.user == address && active(m.membership));
            if with {
                out.push(CommonRoom {
                    room_id: r.room_id.clone(),
                    kind: r.kind,
                    title: r.name.clone().unwrap_or_default(),
                    avatar: r.avatar.clone(),
                });
            }
        }
        out.sort_by_key(|a| a.title.to_lowercase());
        Ok(out)
    }

    /// Addresses of those in the room now (messages are encrypted for them).
    pub(super) async fn active_members(&self, room_id: &str) -> CoreResult<Vec<String>> {
        let fresh = self.with_members(room_id, |age| age.fresh());
        let state = match self.inner.store.members(room_id)? {
            Some(s) if fresh => s,
            _ => self.fetch_members(room_id).await?,
        };
        let mut list: Vec<String> = state
            .members
            .into_iter()
            .filter(|m| active(m.membership))
            .map(|m| m.user)
            .collect();
        if !list.contains(&self.inner.me) {
            list.push(self.inner.me.clone());
        }
        Ok(list)
    }

    /// Room members (from the server, the cache is updated).
    pub async fn members(&self, room_id: &str) -> CoreResult<Vec<MemberItem>> {
        let state = self.fetch_members(room_id).await?;
        // The "online" state of members comes in the stream, but the first state has to be asked
        // for; the list must not wait for it.
        let users = state
            .members
            .iter()
            .filter(|m| active(m.membership))
            .map(|m| m.user.clone())
            .collect();
        let c = self.clone();
        tokio::spawn(async move { c.ask_presence(users).await.ok() });
        let mut list: Vec<MemberItem> = state
            .members
            .into_iter()
            .map(|m| MemberItem {
                display_name: self.display_name(&m.user),
                address: m.user,
                role: m.role,
                active: active(m.membership),
                can_invite: m.can_invite,
                can_create_channels: m.can_create_channels,
            })
            .collect();
        list.sort_by(|a, b| {
            b.active
                .cmp(&a.active)
                .then(b.role.cmp(&a.role))
                .then(a.display_name.cmp(&b.display_name))
        });
        Ok(list)
    }

    /// Adds a person to a group. `history`: they may read what was written before them.
    pub async fn add_member(&self, room_id: &str, address: &str, history: bool) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["rooms", room_id, "members", address],
                None::<&()>,
            )
            .await?;
        // What I write right after this is for them too: the event about them may come later.
        self.refresh_members_soon(room_id);
        // The server passes messages only between those who share a room.
        if history {
            self.send_history_grant(room_id, address).await?;
        }
        Ok(())
    }

    /// Remove a member or, with the own address, leave the group.
    pub async fn remove_member(&self, room_id: &str, address: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::DELETE,
                &["rooms", room_id, "members", address],
                None::<&()>,
            )
            .await?;
        // What I write next is no longer for them.
        self.refresh_members_soon(room_id);
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::MembersAge;

    #[test]
    fn a_late_answer_does_not_replace_newer_members() {
        let mut age = MembersAge::default();
        let before = age.ask();
        age.change();
        assert!(!age.fresh());
        let after = age.ask();
        assert!(age.answer(after));
        assert!(age.fresh());
        assert!(!age.answer(before));

        // An answer from before the change is saved but not trusted.
        let before = age.ask();
        age.change();
        assert!(age.answer(before));
        assert!(!age.fresh());
    }
}
