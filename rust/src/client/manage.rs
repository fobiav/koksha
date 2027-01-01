//! Managing rooms (spec 03 §3.3, §3.9): deletion, roles, channel access, the right to invite,
//! suggested members, who has read.

use koksha_proto::account::ServerStats;
use koksha_proto::encoding::b64_encode;
use koksha_proto::room::{
    AnswerProposalRequest, ChannelAccessRequest, DeleteRoomRequest, DeleteScope,
    MemberRightRequest, ProposalsResponse, ReadersResponse, Role, SetRoleRequest,
};

use super::{Client, ClientUpdate, ProposalItem, ReactorItem, ReaderItem, ServerLoad, UpdateKind};
use crate::error::CoreResult;
use crate::net::Method;

const NO_BODY: Option<&()> = None;

impl Client {
    /// Delete the chat for myself. The other person sees everything as before.
    pub async fn delete_chat_for_me(&self, room_id: &str) -> CoreResult<()> {
        self.delete_room(room_id, DeleteRoomRequest::default())
            .await
    }

    /// Delete the room completely, for everyone. `auth_secret` confirms with the password.
    pub async fn delete_chat_for_all(
        &self,
        room_id: &str,
        auth_secret: [u8; 32],
    ) -> CoreResult<()> {
        self.delete_room(
            room_id,
            DeleteRoomRequest {
                scope: DeleteScope::All,
                auth_secret: Some(b64_encode(&auth_secret)),
            },
        )
        .await
    }

    async fn delete_room(&self, room_id: &str, req: DeleteRoomRequest) -> CoreResult<()> {
        if self.inner.store.is_archived(room_id) {
            self.inner.store.remove_room(room_id)?;
            self.emit(ClientUpdate::of(UpdateKind::Rooms));
            return Ok(());
        }
        self.inner
            .api
            .call(Method::POST, &["rooms", room_id, "delete"], Some(&req))
            .await?;
        self.inner.store.remove_room(room_id)?;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        Ok(())
    }

    /// Make a member an admin or an ordinary member again.
    pub async fn set_role(&self, room_id: &str, user: &str, role: Role) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["rooms", room_id, "members", user, "role"],
                Some(&SetRoleRequest { role }),
            )
            .await
    }

    /// Allow a member to invite to a server with channels.
    pub async fn set_invite_right(&self, room_id: &str, user: &str, on: bool) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["rooms", room_id, "members", user, "invite_right"],
                Some(&MemberRightRequest { on }),
            )
            .await
    }

    /// Allow a member to create channels on a server.
    pub async fn set_channels_right(&self, room_id: &str, user: &str, on: bool) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["rooms", room_id, "members", user, "channels_right"],
                Some(&MemberRightRequest { on }),
            )
            .await
    }

    /// Who sees the channel: all server members or only `members`.
    pub async fn set_channel_access(
        &self,
        channel: &str,
        private: bool,
        members: Vec<String>,
    ) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["rooms", channel, "access"],
                Some(&ChannelAccessRequest { private, members }),
            )
            .await
    }

    /// Suggestions to add a person, waiting for an answer (for an admin).
    pub async fn proposals(&self, room_id: &str) -> CoreResult<Vec<ProposalItem>> {
        let r: ProposalsResponse = self
            .inner
            .api
            .get(&["rooms", room_id, "proposals"], &[])
            .await?;
        let people = r
            .proposals
            .iter()
            .flat_map(|p| [p.user.clone(), p.by.clone()])
            .collect();
        self.fetch_missing_profiles(people);
        Ok(r.proposals
            .into_iter()
            .map(|p| ProposalItem {
                name: self.display_name(&p.user),
                by_name: self.display_name(&p.by),
                address: p.user,
                by: p.by,
                at: p.at,
            })
            .collect())
    }

    /// Suggest adding a person: the owner or an admin decides.
    pub async fn propose_member(&self, room_id: &str, user: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(Method::PUT, &["rooms", room_id, "proposals", user], NO_BODY)
            .await
    }

    pub async fn answer_proposal(&self, room_id: &str, user: &str, accept: bool) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["rooms", room_id, "proposals", user],
                Some(&AnswerProposalRequest { accept }),
            )
            .await
    }

    /// Who read the message (except me); those who hide receipts are not seen.
    pub async fn readers(&self, room_id: &str, event_id: &str) -> CoreResult<Vec<ReaderItem>> {
        let r: ReadersResponse = self
            .inner
            .api
            .get(&["rooms", room_id, "events", event_id, "readers"], &[])
            .await?;
        self.fetch_missing_profiles(r.readers.iter().map(|x| x.user.clone()).collect());
        Ok(r.readers
            .into_iter()
            .filter(|x| x.user != self.inner.me)
            .map(|x| ReaderItem {
                name: self.display_name(&x.user),
                address: x.user,
                at: x.at,
            })
            .collect())
    }

    /// Who reacted to the message, with what and when, the newest first.
    pub fn reactors(&self, event_id: &str) -> CoreResult<Vec<ReactorItem>> {
        Ok(self
            .inner
            .store
            .reactors(event_id)?
            .into_iter()
            .map(|(address, key, at)| ReactorItem {
                name: self.display_name(&address),
                address,
                key,
                at,
            })
            .collect())
    }

    /// Load of the home server (only for its admin).
    pub async fn server_load(&self) -> CoreResult<ServerLoad> {
        let s: ServerStats = self.inner.api.get(&["admin", "stats"], &[]).await?;
        Ok(ServerLoad {
            uptime: s.uptime,
            cpu: s.cpu,
            mem_used: s.mem_used,
            mem_total: s.mem_total,
            mem_app: s.mem_app,
            disk_free: s.disk_free,
            disk_total: s.disk_total,
            uploads: s.uploads,
            online: s.online,
            in_calls: s.in_calls,
            users: s.users,
            messages: s.messages,
        })
    }

    /// Address of the home server and its response time, ms.
    pub async fn server_ping(&self) -> CoreResult<u32> {
        let started = std::time::Instant::now();
        let _: koksha_proto::ServerInfo = self.inner.api.get_root("api/info").await?;
        Ok(u32::try_from(started.elapsed().as_millis()).unwrap_or(u32::MAX))
    }

    pub fn server_url(&self) -> String {
        self.inner.api.base().as_str().to_owned()
    }
}
