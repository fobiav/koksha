//! Servers with channels (spec 03 §3.9): the list, creating a server and channels, reordering, an
//! invite by code and joining by it.

use koksha_proto::room::{
    CreateRoomRequest, JoinSpaceRequest, PatchRoomRequest, RoomKind, RoomSummary, SpaceInvite,
};

use super::{Client, ClientUpdate, RoomItem, SpaceInviteLink, SpaceItem, UpdateKind};
use crate::error::CoreResult;
use crate::net::Method;

/// The domain from `room_id` (`!id@domain`) is the owning server.
fn domain_of(room_id: &str) -> Option<&str> {
    room_id
        .rsplit_once('@')
        .map(|(_, d)| d)
        .filter(|d| !d.is_empty())
}

/// Channel order: by position, then by name.
fn sort_channels(list: &mut [RoomItem]) {
    list.sort_by(|a, b| {
        let pa = a.channel.as_ref().map_or(0, |c| c.position);
        let pb = b.channel.as_ref().map_or(0, |c| c.position);
        pa.cmp(&pb).then_with(|| a.title.cmp(&b.title))
    });
}

impl Client {
    /// Servers with channels by name, each with its channels in order.
    pub fn spaces(&self) -> CoreResult<Vec<SpaceItem>> {
        let all: Vec<RoomItem> = self
            .inner
            .store
            .rooms()?
            .into_iter()
            .filter(|r| matches!(r.kind, RoomKind::Space | RoomKind::Channel))
            .map(|r| self.room_item(r))
            .collect();
        let (spaces, channels): (Vec<_>, Vec<_>) =
            all.into_iter().partition(|r| r.kind == RoomKind::Space);
        let mut out: Vec<SpaceItem> = spaces
            .into_iter()
            .map(|space| {
                let mut list: Vec<RoomItem> = channels
                    .iter()
                    .filter(|c| {
                        c.channel
                            .as_ref()
                            .is_some_and(|i| i.parent == space.room_id)
                    })
                    .cloned()
                    .collect();
                sort_channels(&mut list);
                let unread = list.iter().filter(|c| !c.muted).map(|c| c.unread).sum();
                SpaceItem {
                    space,
                    channels: list,
                    unread,
                }
            })
            .collect();
        out.sort_by(|a, b| {
            a.space
                .title
                .to_lowercase()
                .cmp(&b.space.title.to_lowercase())
        });
        Ok(out)
    }

    /// A new server with the channels "general" and "Voice". Returns its id.
    pub async fn create_space(&self, name: &str) -> CoreResult<String> {
        let id = self
            .create(CreateRoomRequest {
                kind: RoomKind::Space,
                members: Vec::new(),
                name: Some(name.trim().to_owned()),
                parent: None,
                voice: false,
                private: false,
            })
            .await?;
        // Channels are created together with the server: fetch them into the list.
        self.refresh_rooms().await?;
        Ok(id)
    }

    /// A new channel (server admin). For a private one `members` are added at once.
    pub async fn create_channel(
        &self,
        space: &str,
        name: &str,
        voice: bool,
        private: bool,
        members: Vec<String>,
    ) -> CoreResult<String> {
        self.create(CreateRoomRequest {
            kind: RoomKind::Channel,
            members,
            name: Some(name.trim().to_owned()),
            parent: Some(space.to_owned()),
            voice,
            private,
        })
        .await
    }

    /// Put a channel at `position` (smaller is higher).
    pub async fn move_channel(&self, channel: &str, position: i32) -> CoreResult<()> {
        let req = PatchRoomRequest {
            position: Some(position),
            ..PatchRoomRequest::default()
        };
        let room: RoomSummary = self
            .inner
            .api
            .send(Method::PATCH, &["rooms", channel], &req)
            .await?;
        self.inner.store.put_room(&room)?;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        Ok(())
    }

    /// Invite code of the server (admin); `renew` makes a new one, the previous stops working.
    /// `history`: those who join by the link may read what was written before them.
    pub async fn space_invite(
        &self,
        space: &str,
        renew: bool,
        history: bool,
    ) -> CoreResult<SpaceInviteLink> {
        let path = ["spaces", space, "invite"];
        let inv: SpaceInvite = if renew {
            self.inner.api.send(Method::POST, &path, &()).await?
        } else {
            self.inner.api.get(&path, &[]).await?
        };
        let grant = match history {
            true => Some(self.history_grant(space, None)?.in_link()),
            false => None,
        };
        Ok(SpaceInviteLink {
            link: self.space_link(space, &inv.code, grant.as_deref()),
            code: inv.code,
        })
    }

    fn space_link(&self, space: &str, code: &str, history: Option<&str>) -> String {
        let mine = domain_of(&self.inner.me);
        let owner = domain_of(space).unwrap_or_default();
        let base = if mine == Some(owner) {
            self.inner
                .api
                .base()
                .as_str()
                .trim_end_matches('/')
                .to_owned()
        } else {
            format!("https://{owner}")
        };
        let mut frag = url::form_urlencoded::Serializer::new(String::new());
        frag.append_pair("space", space).append_pair("code", code);
        if let Some(name) = self.room(space).ok().flatten().map(|r| r.title) {
            frag.append_pair("name", &name);
        }
        if let Some(history) = history {
            frag.append_pair("history", history);
        }
        let frag = frag.finish();
        format!("{base}/join#{frag}")
    }

    /// Invite a person: a direct message with the link. Returns the direct chat.
    pub async fn send_space_invite(
        &self,
        space: &str,
        address: &str,
        history: bool,
    ) -> CoreResult<String> {
        let invite = self.space_invite(space, false, history).await?;
        let dm = self.open_dm(address).await?;
        self.send_message(
            &dm,
            &invite.link,
            None,
            None,
            Vec::new(),
            Default::default(),
        )?;
        Ok(dm)
    }

    /// Join a server with channels by a code. `history` is the permission from the invite to read
    /// what was written before. Returns the server id.
    pub async fn join_space(
        &self,
        space: &str,
        code: &str,
        history: Option<&str>,
    ) -> CoreResult<String> {
        let req = JoinSpaceRequest {
            space: space.trim().to_owned(),
            code: code.trim().to_owned(),
        };
        let room: RoomSummary = self
            .inner
            .api
            .send(Method::POST, &["spaces", "join"], &req)
            .await?;
        self.inner.store.put_room(&room)?;
        // Channels arrive as invitations: fetch them at once.
        self.refresh_rooms().await?;
        if let Some(history) = history {
            self.take_link_grant(&room.room_id, history)?;
        }
        Ok(room.room_id)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn owner_domain() {
        assert_eq!(domain_of("!abc@koksha.space"), Some("koksha.space"));
        assert_eq!(domain_of("abc"), None);
    }
}
