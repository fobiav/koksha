//! Messaging for the interface: one [`KokshaClient`] per logged-in account. All long operations run
//! in the core's runtime (`client::runtime`).

use std::future::Future;
use std::path::PathBuf;

use flutter_rust_bridge::frb;
pub use koksha_proto::room::{ChannelInfo, Role, RoomKind};

use crate::account::Session;
pub use crate::client::admin::{
    KnownServerItem, KnownServerList, ServerSettingChange, ServerSettingItem, ServerSettingKind,
    ServerUserItem,
};
pub use crate::client::outage::Outage;
pub use crate::client::types::{
    Attachment, CallInfo, CallKey, CallLogItem, CallMemberInfo, ClientUpdate, CommonRoom,
    ContactsView, FoundMessage, FoundPage, InviteRight, ItemKind, JoinedCall, LastMessage,
    LinkState, MemberItem, MentionGroup, MentionKind, MentionList, MentionPick, MessageQuery,
    MessageSearchPage, OneTimeInviteLink, P2pFile, P2pState, P2pTransfer, Person,
    PersonalInviteLink, PresenceActivity, PresenceInfo, PrivacySettings, ProposalItem,
    ReactionGroup, ReactionUser, ReactorItem, ReaderItem, ReplyPreview, Report, ReportItem,
    ReportKind, ReportState, RequestItem, RoomItem, ScheduledItem, SecretChatItem, SecretMessage,
    SecretState, SendOptions, SendState, ServerFile, ServerFileKind, ServerFiles, ServerLoad,
    ShowOnlineTo, SpaceInviteLink, SpaceItem, Sticker, StickerInfo, StickerPack, StickerPackRef,
    TimelineItem, TimelinePage, UpdateKind, UserStatus,
};
use crate::client::{self as core, Client, PersonNote, runtime};
use crate::error::{CoreError, CoreErrorKind};
use crate::frb_generated::StreamSink;

#[frb(mirror(RoomKind))]
pub enum _RoomKind {
    Dm,
    Group,
    Saved,
    Space,
    Channel,
}

#[frb(mirror(ChannelInfo))]
pub struct _ChannelInfo {
    pub parent: String,
    pub voice: bool,
    pub private: bool,
    pub position: i32,
}

#[frb(mirror(Role))]
pub enum _Role {
    Member,
    Admin,
    Owner,
}

type R<T> = Result<T, CoreError>;

/// An own report as a text file, for where nobody gets them.
#[frb(sync)]
pub fn report_file(report: Report, journal: Option<String>) -> String {
    core::reports::report_file(&report, None, journal.as_deref())
}

/// Runs work in the core's runtime.
pub(super) async fn on_core<T: Send + 'static>(
    f: impl Future<Output = R<T>> + Send + 'static,
) -> R<T> {
    runtime()
        .spawn(f)
        .await
        .map_err(|e| CoreError::new(CoreErrorKind::Storage, format!("a core task crashed: {e}")))?
}

/// Call data (drawings and so on) over the LiveKit channel: encrypted with a subkey of the call
/// key, so the LiveKit server cannot read it.
fn call_data_key(key: &[u8]) -> R<[u8; 32]> {
    let key: [u8; 32] = key
        .try_into()
        .map_err(|_| CoreError::new(CoreErrorKind::Crypto, "the call key is 32 bytes"))?;
    Ok(crate::crypto::aead::subkey(&key, "koksha call data"))
}

#[frb(sync)]
pub fn seal_call_data(key: Vec<u8>, plain: Vec<u8>) -> R<Vec<u8>> {
    Ok(crate::crypto::aead::seal(&call_data_key(&key)?, &plain))
}

#[frb(sync)]
pub fn open_call_data(key: Vec<u8>, data: Vec<u8>) -> R<Vec<u8>> {
    crate::crypto::aead::open(&call_data_key(&key)?, &data)
}

/// Verification code of call encryption: five emoji, the same for all participants.
#[frb(sync)]
pub fn call_code(key: Vec<u8>) -> Vec<String> {
    crate::crypto::emoji_code("koksha call", &key)
}

/// Deletes local account data (after logging out).
#[frb(sync)]
pub fn delete_local_data(data_dir: String, address: String) -> R<()> {
    core::delete_local_data(&PathBuf::from(data_dir), &address)
}

#[frb(opaque)]
pub struct KokshaClient(Client);

impl KokshaClient {
    pub(crate) fn core(&self) -> Client {
        self.0.clone()
    }

    /// Opens the local database of the account; `data_dir` is the app data folder.
    #[frb(sync)]
    pub fn open(session: Session, data_dir: String) -> R<KokshaClient> {
        Client::open(&session, &PathBuf::from(data_dir)).map(KokshaClient)
    }

    #[frb(sync)]
    pub fn me(&self) -> String {
        self.0.me().to_owned()
    }

    /// What to call people whose accounts are deleted.
    #[frb(sync)]
    pub fn set_deleted_name(&self, name: String) {
        self.0.set_deleted_name(name);
    }

    /// Starts the event stream.
    #[frb(sync)]
    pub fn start(&self) {
        self.0.start();
    }

    #[frb(sync)]
    pub fn stop(&self) {
        self.0.stop();
    }

    /// Stream of changes for the interface.
    pub fn updates(&self, sink: StreamSink<ClientUpdate>) {
        let client = self.0.clone();
        let mut rx = client.subscribe();
        runtime().spawn(async move {
            loop {
                match rx.recv().await {
                    Ok(u) => {
                        if sink.add(u).is_err() {
                            return;
                        }
                    }
                    // Fell behind: let the interface read everything again. An update of the
                    // timeline without a room is about every chat.
                    Err(tokio::sync::broadcast::error::RecvError::Lagged(_)) => {
                        for update in [
                            ClientUpdate::connection(client.link()),
                            ClientUpdate::of(UpdateKind::Timeline),
                            ClientUpdate::of(UpdateKind::Rooms),
                        ] {
                            if sink.add(update).is_err() {
                                return;
                            }
                        }
                    }
                    Err(_) => return,
                }
            }
        });
    }

    // --- rooms ------------------------------------------------------------

    #[frb(sync)]
    pub fn rooms(&self) -> R<Vec<RoomItem>> {
        self.0.rooms()
    }

    #[frb(sync)]
    pub fn room(&self, room_id: String) -> R<Option<RoomItem>> {
        self.0.room(&room_id)
    }

    pub async fn refresh_rooms(&self) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.refresh_rooms().await }).await
    }

    /// A new password: the other devices are logged out. Returns the session to keep.
    pub async fn change_password(
        &self,
        session: Session,
        old: String,
        new_password: String,
    ) -> R<Session> {
        let c = self.0.clone();
        on_core(async move { c.change_password(&session, &old, &new_password).await }).await
    }

    pub async fn open_dm(&self, address: String) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.open_dm(&address).await }).await
    }

    pub async fn create_group(&self, name: String, members: Vec<String>) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.create_group(&name, members).await }).await
    }

    pub async fn saved_room(&self) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.saved_room().await }).await
    }

    // --- servers with channels ----------------------------------------------

    #[frb(sync)]
    pub fn spaces(&self) -> R<Vec<SpaceItem>> {
        self.0.spaces()
    }

    pub async fn create_space(&self, name: String) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.create_space(&name).await }).await
    }

    pub async fn create_channel(
        &self,
        space: String,
        name: String,
        voice: bool,
        private: bool,
        members: Vec<String>,
    ) -> R<String> {
        let c = self.0.clone();
        on_core(async move {
            c.create_channel(&space, &name, voice, private, members)
                .await
        })
        .await
    }

    pub async fn move_channel(&self, channel: String, position: i32) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.move_channel(&channel, position).await }).await
    }

    pub async fn space_invite(
        &self,
        space: String,
        renew: bool,
        history: bool,
    ) -> R<SpaceInviteLink> {
        let c = self.0.clone();
        on_core(async move { c.space_invite(&space, renew, history).await }).await
    }

    /// Invite a person to a server: a direct message with the link.
    pub async fn send_space_invite(
        &self,
        space: String,
        address: String,
        history: bool,
    ) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.send_space_invite(&space, &address, history).await }).await
    }

    pub async fn join_space(
        &self,
        space: String,
        code: String,
        history: Option<String>,
    ) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.join_space(&space, &code, history.as_deref()).await }).await
    }

    /// Rename a group, a server with channels or a channel.
    pub async fn rename_group(&self, room_id: String, name: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.rename_group(&room_id, &name).await }).await
    }

    pub async fn members(&self, room_id: String) -> R<Vec<MemberItem>> {
        let c = self.0.clone();
        on_core(async move { c.members(&room_id).await }).await
    }

    /// `history`: the person may read what was written before them.
    pub async fn add_member(&self, room_id: String, address: String, history: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.add_member(&room_id, &address, history).await }).await
    }

    pub async fn remove_member(&self, room_id: String, address: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.remove_member(&room_id, &address).await }).await
    }

    // --- timeline ---------------------------------------------------------

    pub async fn timeline(&self, room_id: String, before: Option<i64>) -> R<TimelinePage> {
        let c = self.0.clone();
        on_core(async move { c.timeline(&room_id, before).await }).await
    }

    /// Search in one chat, see [`Client::search_messages`].
    pub async fn search_messages(
        &self,
        room_id: String,
        query: MessageQuery,
        before: Option<i64>,
    ) -> R<MessageSearchPage> {
        let c = self.0.clone();
        on_core(async move { c.search_messages(&room_id, &query, before).await }).await
    }

    /// Search in all chats, see [`Client::search_everywhere`].
    pub async fn search_everywhere(
        &self,
        query: MessageQuery,
        before: Option<i64>,
    ) -> R<FoundPage> {
        let c = self.0.clone();
        on_core(async move { c.search_everywhere(&query, before) }).await
    }

    /// Who gets reports about errors and suggestions; `None`: nobody.
    pub async fn reports_to(&self) -> R<Option<String>> {
        let c = self.0.clone();
        on_core(async move { c.reports_to().await }).await
    }

    pub async fn send_report(&self, report: Report, journal: Option<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.send_report(&report, journal).await }).await
    }

    /// Reports I have got, the newest first.
    pub async fn reports(&self) -> R<Vec<ReportItem>> {
        let c = self.0.clone();
        on_core(async move { c.reports() }).await
    }

    /// The list has been seen up to the report sent at `ts`.
    pub async fn reports_seen(&self, ts: i64) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.reports_seen(ts).await }).await
    }

    pub async fn set_reports_state(&self, ids: Vec<String>, state: ReportState) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_reports_state(&ids, state).await }).await
    }

    pub async fn report_journal(&self, item: ReportItem) -> R<Option<String>> {
        let c = self.0.clone();
        on_core(async move { c.report_journal(&item).await }).await
    }

    /// One report as a text file, several as an archive.
    pub async fn export_reports(&self, items: Vec<ReportItem>, dest: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.export_reports(items, &PathBuf::from(dest)).await }).await
    }

    /// Puts a message in the queue; returns `txn_id`.
    #[frb(sync)]
    pub fn send_message(
        &self,
        room_id: String,
        text: String,
        reply_to: Option<String>,
        quote: Option<String>,
        attachments: Vec<Attachment>,
        options: SendOptions,
    ) -> R<String> {
        self.0
            .send_message(&room_id, &text, reply_to, quote, attachments, options)
    }

    /// Schedule a message for `send_at` (ms).
    #[allow(clippy::too_many_arguments)]
    pub async fn schedule_message(
        &self,
        room_id: String,
        text: String,
        reply_to: Option<String>,
        quote: Option<String>,
        attachments: Vec<Attachment>,
        options: SendOptions,
        send_at: i64,
    ) -> R<ScheduledItem> {
        let c = self.0.clone();
        on_core(async move {
            c.schedule_message(
                &room_id,
                &text,
                reply_to,
                quote,
                attachments,
                options,
                send_at,
            )
            .await
        })
        .await
    }

    /// Own scheduled messages (`room_id`: only of this room).
    pub async fn scheduled(&self, room_id: Option<String>) -> R<Vec<ScheduledItem>> {
        let c = self.0.clone();
        on_core(async move { c.scheduled(room_id).await }).await
    }

    pub async fn cancel_scheduled(&self, id: String, room_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.cancel_scheduled(&id, &room_id).await }).await
    }

    /// Own and added sticker packs (in panel order).
    #[frb(sync)]
    pub fn sticker_packs(&self) -> Vec<StickerPackRef> {
        self.0.sticker_packs()
    }

    /// A whole pack (pictures are downloaded like ordinary attachments).
    pub async fn sticker_pack(&self, pack: StickerPackRef) -> R<StickerPack> {
        let c = self.0.clone();
        on_core(async move { c.sticker_pack(&pack).await }).await
    }

    /// Create an own pack from PNG, WebP or GIF pictures (up to 512 KB).
    pub async fn create_sticker_pack(&self, name: String, paths: Vec<String>) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.create_sticker_pack(&name, paths).await }).await
    }

    /// Change an own pack: a new name, keep `keep`, add pictures.
    pub async fn edit_sticker_pack(
        &self,
        pack: StickerPackRef,
        name: String,
        keep: Vec<Sticker>,
        add_paths: Vec<String>,
    ) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.edit_sticker_pack(&pack, &name, keep, add_paths).await }).await
    }

    /// Add someone's pack.
    pub async fn add_sticker_pack(&self, pack: StickerPackRef) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.add_sticker_pack(&pack).await }).await
    }

    pub async fn remove_sticker_pack(&self, uri: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.remove_sticker_pack(&uri).await }).await
    }

    /// Delete an own pack with its files from the server.
    pub async fn delete_sticker_pack(&self, pack: StickerPackRef) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.delete_sticker_pack(&pack).await }).await
    }

    /// Send a sticker; returns `txn_id`.
    #[frb(sync)]
    pub fn send_sticker(
        &self,
        room_id: String,
        pack: StickerPackRef,
        sticker: Sticker,
    ) -> R<String> {
        self.0.send_sticker(&room_id, &pack, &sticker)
    }

    /// A disappearing message was opened; returns when it disappears (ms).
    pub async fn message_viewed(&self, room_id: String, event_id: String) -> R<i64> {
        let c = self.0.clone();
        on_core(async move { c.message_viewed(&room_id, &event_id).await }).await
    }

    /// Forward messages to a room; returns how many went to the queue.
    #[frb(sync)]
    pub fn forward_messages(
        &self,
        room_id: String,
        event_ids: Vec<String>,
        hide_author: bool,
    ) -> R<u32> {
        self.0.forward_messages(&room_id, event_ids, hide_author)
    }

    #[frb(sync)]
    pub fn retry_send(&self, txn_id: String) -> R<()> {
        self.0.retry_send(&txn_id)
    }

    #[frb(sync)]
    pub fn discard_pending(&self, txn_id: String) -> R<()> {
        self.0.discard_pending(&txn_id)
    }

    pub async fn edit_message(&self, room_id: String, event_id: String, text: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.edit_message(&room_id, &event_id, &text).await }).await
    }

    /// Delete messages: they leave the timeline at once.
    pub async fn delete_messages(&self, room_id: String, event_ids: Vec<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.delete_messages(&room_id, event_ids).await }).await
    }

    /// Delete messages only for me, on all own devices.
    pub async fn dismiss_messages(&self, event_ids: Vec<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.dismiss_messages(event_ids).await }).await
    }

    pub async fn toggle_reaction(&self, room_id: String, event_id: String, key: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.toggle_reaction(&room_id, &event_id, &key).await }).await
    }

    /// Pinned messages of the room, recently pinned first.
    pub async fn pins(&self, room_id: String) -> R<Vec<TimelineItem>> {
        let c = self.0.clone();
        on_core(async move { c.pins(&room_id).await }).await
    }

    /// Pin or unpin a message.
    pub async fn pin_message(&self, room_id: String, event_id: String, on: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.pin_message(&room_id, &event_id, on).await }).await
    }

    /// A person's avatar address (`koksha-file://…`) from the profile cache.
    #[frb(sync)]
    pub fn avatar_of(&self, address: String) -> Option<String> {
        self.0.avatar_of(&address)
    }

    /// Download an avatar to the file `dest`, checking its hash.
    pub async fn download_avatar(&self, uri: String, dest: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.download_avatar(&uri, dest.as_ref()).await }).await
    }

    /// Set or remove the picture of a group or server.
    pub async fn set_room_avatar(&self, room_id: String, image: Option<Vec<u8>>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_room_avatar(&room_id, image).await }).await
    }

    pub async fn mark_read(&self, room_id: String, event_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.mark_read(&room_id, &event_id).await }).await
    }

    // --- chat settings (shared by devices) -------------------------------

    pub async fn set_pinned(&self, room_id: String, pinned: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_pinned(&room_id, pinned).await }).await
    }

    /// `until` is until when (ms), `0` forever, `None` turns sound on.
    pub async fn set_muted(&self, room_id: String, until: Option<i64>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_muted(&room_id, until).await }).await
    }

    /// Whom I may mention in a room.
    pub async fn mention_list(&self, room_id: String) -> R<MentionList> {
        let c = self.0.clone();
        on_core(async move { c.mention_list(&room_id).await }).await
    }

    /// Mentions of me in this room do not notify: by name, or with everybody (`group`).
    pub async fn set_mentions_quiet(&self, room_id: String, group: bool, quiet: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_mentions_quiet(&room_id, group, quiet).await }).await
    }

    pub async fn set_marked_unread(&self, room_id: String, unread: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_marked_unread(&room_id, unread).await }).await
    }

    pub async fn set_alias(&self, address: String, alias: Option<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_alias(&address, alias).await }).await
    }

    pub async fn set_note(&self, address: String, note: Option<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_note(&address, note).await }).await
    }

    #[frb(sync)]
    pub fn person_note(&self, address: String) -> PersonNote {
        self.0.person_note(&address)
    }

    // --- status and "online" --------------------------------------------------

    /// How a person is seen now; `None` if not known yet.
    #[frb(sync)]
    pub fn presence_of(&self, user: String) -> Option<PresenceInfo> {
        self.0.presence_of(&user)
    }

    /// The device has been idle for long ("sleeping") or the person is back.
    #[frb(sync)]
    pub fn set_idle(&self, idle: bool) {
        self.0.set_idle(idle);
    }

    /// The app is closed or in the background of a phone: it only receives, the person is not
    /// online.
    #[frb(sync)]
    pub fn set_away(&self, away: bool) {
        self.0.set_away(away);
    }

    /// Find out now whether the connection is alive (the phone woke up or changed its network).
    #[frb(sync)]
    pub fn check_connection(&self) {
        self.0.check_connection();
    }

    #[frb(sync)]
    pub fn privacy(&self) -> PrivacySettings {
        self.0.privacy()
    }

    pub async fn set_privacy(&self, settings: PrivacySettings) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_privacy(settings).await }).await
    }

    /// Whether I forbid recording calls with me (shared by all devices).
    #[frb(sync)]
    pub fn no_rec(&self) -> bool {
        self.0.no_rec()
    }

    pub async fn set_no_rec(&self, enabled: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_no_rec(enabled).await }).await
    }

    #[frb(sync)]
    pub fn send_typing(&self, room_id: String, active: bool) {
        self.0.send_typing(&room_id, active);
    }

    // --- direct file transfer ----------------------------------------------

    /// Servers that tell a device its external address (`host:port`): for direct streams.
    pub async fn stun(&self) -> R<Vec<String>> {
        let c = self.0.clone();
        on_core(async move { Ok(c.stun().await) }).await
    }

    /// The largest file for an ordinary upload, bytes; 0 if unknown.
    pub async fn file_max(&self) -> R<u64> {
        let c = self.0.clone();
        on_core(async move { c.file_max().await }).await
    }

    /// Send a file directly, without uploading to the server. A large file is first read whole,
    /// which takes long (hashes of the pieces).
    pub async fn send_p2p_file(&self, room_id: String, path: String, caption: String) -> R<String> {
        let c = self.0.clone();
        on_core(async move {
            c.send_p2p_file(&room_id, &PathBuf::from(path), &caption)
                .await
        })
        .await
    }

    #[frb(sync)]
    pub fn p2p_transfer(&self, file_id: String) -> P2pTransfer {
        self.0.p2p_transfer(&file_id)
    }

    pub async fn p2p_download(&self, room_id: String, event_id: String, dir: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.p2p_download(&room_id, &event_id, &PathBuf::from(dir)) }).await
    }

    #[frb(sync)]
    pub fn p2p_cancel(&self, file_id: String) {
        self.0.p2p_cancel(&file_id);
    }

    pub async fn p2p_set_seeding(&self, file_id: String, enabled: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.p2p_set_seeding(&file_id, enabled).await }).await
    }

    // --- secret chats (memory only) --------------------------------------

    #[frb(sync)]
    pub fn secret_chats(&self) -> Vec<SecretChatItem> {
        self.0.secret_chats()
    }

    #[frb(sync)]
    pub fn secret_messages(&self, chat_id: String) -> Vec<SecretMessage> {
        self.0.secret_messages(&chat_id)
    }

    pub async fn secret_open(&self, peer: String) -> R<String> {
        let c = self.0.clone();
        on_core(async move { c.secret_open(&peer).await }).await
    }

    pub async fn secret_accept(&self, chat_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.secret_accept(&chat_id).await }).await
    }

    pub async fn secret_send(
        &self,
        chat_id: String,
        text: String,
        ttl: Option<u32>,
        file: Option<String>,
    ) -> R<SecretMessage> {
        let c = self.0.clone();
        on_core(async move {
            c.secret_send(&chat_id, &text, ttl, file.as_ref().map(|f| f.as_ref()))
                .await
        })
        .await
    }

    /// A decrypted file of a secret chat message (not written to disk).
    pub async fn secret_file(&self, chat_id: String, id: String) -> R<Vec<u8>> {
        let c = self.0.clone();
        on_core(async move { c.secret_file(&chat_id, &id).await }).await
    }

    pub async fn secret_viewed(&self, chat_id: String, id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.secret_viewed(&chat_id, &id).await }).await
    }

    pub async fn secret_close(&self, chat_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.secret_close(&chat_id).await }).await
    }

    #[frb(sync)]
    pub fn secret_dismiss(&self, chat_id: String) {
        self.0.secret_dismiss(&chat_id)
    }

    /// A person with a fresh profile (for the card).
    pub async fn refresh_person(&self, address: String) -> R<Person> {
        let c = self.0.clone();
        on_core(async move { c.refresh_person(&address).await }).await
    }

    /// Groups and servers in common with a person.
    pub async fn common_rooms(&self, address: String) -> R<Vec<CommonRoom>> {
        let c = self.0.clone();
        on_core(async move { c.common_rooms(&address).await }).await
    }

    /// Own uploads on the home server and the space used.
    pub async fn server_files(&self) -> R<ServerFiles> {
        let c = self.0.clone();
        on_core(async move { c.server_files().await }).await
    }

    /// Delete own uploads from the server.
    pub async fn delete_server_files(&self, uris: Vec<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.delete_server_files(&uris).await }).await
    }

    pub async fn upload_file(&self, path: String) -> R<Attachment> {
        let c = self.0.clone();
        on_core(async move { c.upload_file(&PathBuf::from(path)).await }).await
    }

    /// Upload data from memory as an encrypted file.
    pub async fn upload_blob(&self, name: String, data: Vec<u8>) -> R<Attachment> {
        let c = self.0.clone();
        on_core(async move { c.upload_bytes(name, data).await }).await
    }

    /// Download and decrypt a file into memory.
    pub async fn download_blob(&self, attachment: Attachment) -> R<Vec<u8>> {
        let c = self.0.clone();
        on_core(async move { c.download_bytes(&attachment).await }).await
    }

    pub async fn download_file(&self, attachment: Attachment, dest: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.download_file(&attachment, &PathBuf::from(dest)).await }).await
    }

    // --- managing rooms ------------------------------------------------------

    /// Delete the chat only for myself.
    pub async fn delete_chat_for_me(&self, room_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.delete_chat_for_me(&room_id).await }).await
    }

    /// Delete a direct chat for both, a group, channel or server for everyone (with the password).
    pub async fn delete_chat_for_all(
        &self,
        session: Session,
        room_id: String,
        password: String,
    ) -> R<()> {
        let c = self.0.clone();
        on_core(async move {
            let auth = crate::account::current_auth_secret(&session, &password).await?;
            c.delete_chat_for_all(&room_id, auth).await
        })
        .await
    }

    pub async fn set_role(&self, room_id: String, user: String, role: Role) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_role(&room_id, &user, role).await }).await
    }

    pub async fn set_invite_right(&self, room_id: String, user: String, enabled: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_invite_right(&room_id, &user, enabled).await }).await
    }

    pub async fn set_channels_right(&self, room_id: String, user: String, enabled: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_channels_right(&room_id, &user, enabled).await }).await
    }

    pub async fn set_channel_access(
        &self,
        channel: String,
        private: bool,
        members: Vec<String>,
    ) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_channel_access(&channel, private, members).await }).await
    }

    pub async fn proposals(&self, room_id: String) -> R<Vec<ProposalItem>> {
        let c = self.0.clone();
        on_core(async move { c.proposals(&room_id).await }).await
    }

    pub async fn propose_member(&self, room_id: String, user: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.propose_member(&room_id, &user).await }).await
    }

    pub async fn answer_proposal(&self, room_id: String, user: String, accept: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.answer_proposal(&room_id, &user, accept).await }).await
    }

    /// Who read the message and when.
    pub async fn readers(&self, room_id: String, event_id: String) -> R<Vec<ReaderItem>> {
        let c = self.0.clone();
        on_core(async move { c.readers(&room_id, &event_id).await }).await
    }

    /// Who reacted to the message, with what and when, the newest first.
    pub async fn reactors(&self, event_id: String) -> R<Vec<ReactorItem>> {
        let c = self.0.clone();
        on_core(async move { c.reactors(&event_id) }).await
    }

    /// Load of the home server (for its admin).
    pub async fn server_load(&self) -> R<ServerLoad> {
        let c = self.0.clone();
        on_core(async move { c.server_load().await }).await
    }

    // --- server administration ---------------------------------------------

    pub async fn admin_settings(&self) -> R<Vec<ServerSettingItem>> {
        let c = self.0.clone();
        on_core(async move { c.admin_settings().await }).await
    }

    /// The server restarts to apply the changes.
    pub async fn set_admin_settings(&self, changes: Vec<ServerSettingChange>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_admin_settings(changes).await }).await
    }

    pub async fn admin_users(&self) -> R<Vec<ServerUserItem>> {
        let c = self.0.clone();
        on_core(async move { c.admin_users().await }).await
    }

    /// `null` keeps the right or the access as it is.
    pub async fn set_admin_user(
        &self,
        username: String,
        admin: Option<bool>,
        disabled: Option<bool>,
        can_invite: Option<bool>,
    ) -> R<()> {
        let c = self.0.clone();
        on_core(async move {
            c.set_admin_user(&username, admin, disabled, can_invite)
                .await
        })
        .await
    }

    pub async fn admin_servers(&self) -> R<KnownServerList> {
        let c = self.0.clone();
        on_core(async move { c.admin_servers().await }).await
    }

    pub async fn add_known_server(&self, domain: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.add_known_server(&domain).await }).await
    }

    // --- outage of the home server -------------------------------------------

    /// The home server has not been answering for a while.
    #[frb(sync)]
    pub fn outage(&self) -> R<Option<Outage>> {
        self.0.outage()
    }

    /// The backup server answers while the home one does not.
    pub async fn can_use_backup(&self) -> bool {
        let c = self.0.clone();
        runtime()
            .spawn(async move { c.can_use_backup().await })
            .await
            .unwrap_or(false)
    }

    /// Response time of the home server, ms.
    pub async fn server_ping(&self) -> R<u32> {
        let c = self.0.clone();
        on_core(async move { c.server_ping().await }).await
    }

    #[frb(sync)]
    pub fn server_url(&self) -> String {
        self.0.server_url()
    }

    // --- app settings --------------------------------------------------------

    /// A personal app setting shared by own devices.
    #[frb(sync)]
    pub fn client_pref(&self, key: String) -> Option<String> {
        self.0.client_pref(&key)
    }

    pub async fn set_client_pref(&self, key: String, value: Option<String>) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_client_pref(&key, value).await }).await
    }

    /// An entry of this device only in the encrypted database (drafts).
    #[frb(sync)]
    pub fn local_value(&self, key: String) -> R<Option<String>> {
        self.0.local_value(&key)
    }

    #[frb(sync)]
    pub fn set_local_value(&self, key: String, value: String) -> R<()> {
        self.0.set_local_value(&key, &value)
    }

    /// Colour of a person's name (`#rrggbb`).
    #[frb(sync)]
    pub fn color_of(&self, address: String) -> Option<String> {
        self.0.color_of(&address)
    }

    pub async fn send_scheduled_now(&self, id: String, room_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.send_scheduled_now(&id, &room_id).await }).await
    }

    pub async fn personal_invite(&self, renew: bool) -> R<PersonalInviteLink> {
        let c = self.0.clone();
        on_core(async move { c.personal_invite(renew).await }).await
    }

    pub async fn one_time_invites(&self) -> R<Vec<OneTimeInviteLink>> {
        let c = self.0.clone();
        on_core(async move { c.one_time_invites().await }).await
    }

    pub async fn add_one_time_invite(&self) -> R<OneTimeInviteLink> {
        let c = self.0.clone();
        on_core(async move { c.add_one_time_invite().await }).await
    }

    pub async fn delete_one_time_invite(&self, code: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.delete_one_time_invite(&code).await }).await
    }

    pub async fn mute_in_call(&self, room_id: String, user: String, enabled: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.mute_in_call(&room_id, &user, enabled).await }).await
    }

    /// A Telegram sticker pack by link, as an own pack.
    pub async fn import_telegram_pack(&self, link: String) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.import_telegram_pack(&link).await }).await
    }

    /// Bring a pack from Telegram up to date; `false` if nothing has changed there.
    pub async fn update_telegram_pack(&self, pack: StickerPackRef) -> R<bool> {
        let c = self.0.clone();
        on_core(async move { c.update_telegram_pack(&pack).await }).await
    }

    /// Update all packs from Telegram, at most once a day.
    pub async fn update_telegram_packs(&self) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.update_telegram_packs().await }).await
    }

    /// A picture as a sticker in an own pack (without a pack, in a new one called `name`).
    pub async fn add_sticker_image(
        &self,
        pack: Option<StickerPackRef>,
        name: String,
        data: Vec<u8>,
        emoji: Option<String>,
    ) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.add_sticker_image(pack, &name, data, emoji).await }).await
    }

    /// Someone's sticker into an own pack.
    pub async fn copy_sticker(
        &self,
        sticker: Attachment,
        emoji: Option<String>,
        pack: Option<StickerPackRef>,
        name: String,
    ) -> R<StickerPackRef> {
        let c = self.0.clone();
        on_core(async move { c.copy_sticker(&sticker, emoji, pack, &name).await }).await
    }

    // --- calls --------------------------------------------------------------

    /// The current call in a room.
    pub async fn call(&self, room_id: String) -> R<Option<CallInfo>> {
        let c = self.0.clone();
        on_core(async move { c.call(&room_id).await }).await
    }

    /// Calls the client knows about (incoming ones at startup).
    #[frb(sync)]
    pub fn known_calls(&self) -> Vec<CallInfo> {
        self.0.known_calls()
    }

    pub async fn join_call(&self, room_id: String) -> R<JoinedCall> {
        let c = self.0.clone();
        on_core(async move { c.join_call(&room_id).await }).await
    }

    pub async fn leave_call(&self, room_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.leave_call(&room_id).await }).await
    }

    pub async fn decline_call(&self, room_id: String, call_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.decline_call(&room_id, &call_id).await }).await
    }

    /// How much (kbit/s) the own stream may take of the channel of the call server when it wants
    /// `kbps`; `None`: as much as it wants.
    pub async fn call_stream(&self, room_id: String, kbps: u32) -> R<Option<u32>> {
        let c = self.0.clone();
        on_core(async move { c.call_stream(&room_id, kbps).await }).await
    }

    pub async fn ping_call(&self, room_id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.ping_call(&room_id).await }).await
    }

    /// Send the call key to devices in the call (empty `to` means all but myself).
    pub async fn send_call_key(
        &self,
        room_id: String,
        call_id: String,
        key: Vec<u8>,
        index: u8,
        to: Vec<String>,
    ) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.send_call_key(&room_id, &call_id, key, index, to).await }).await
    }

    pub async fn contacts(&self) -> R<ContactsView> {
        let c = self.0.clone();
        on_core(async move { c.contacts().await }).await
    }

    /// `true`: the request was accepted at once.
    pub async fn request_contact(
        &self,
        address: String,
        note: Option<String>,
        code: Option<String>,
    ) -> R<bool> {
        let c = self.0.clone();
        on_core(async move { c.request_contact(&address, note, code).await }).await
    }

    pub async fn accept_request(&self, id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.accept_request(&id).await }).await
    }

    pub async fn decline_request(&self, id: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.decline_request(&id).await }).await
    }

    pub async fn remove_contact(&self, address: String) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.remove_contact(&address).await }).await
    }

    pub async fn set_blocked(&self, address: String, blocked: bool) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.set_blocked(&address, blocked).await }).await
    }

    pub async fn search_people(&self, query: String) -> R<Vec<Person>> {
        let c = self.0.clone();
        on_core(async move { c.search_people(&query).await }).await
    }

    /// Send new room keys to the backup (before logging out).
    pub async fn sync_key_backup(&self) -> R<()> {
        let c = self.0.clone();
        on_core(async move { c.sync_key_backup().await }).await
    }
}
