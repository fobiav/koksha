//! Messaging data the interface sees. Only what is ready to show: decrypted, grouped, with names.

pub use koksha_proto::room::{ChannelInfo, Role, RoomKind};

/// State of the connection to the server.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LinkState {
    Connecting,
    Online,
    Offline,
}

/// Kind of change.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UpdateKind {
    /// Connection to the server: see `connection`.
    Connection,
    /// Chat list.
    Rooms,
    /// Timeline of the room `room_id`.
    Timeline,
    Contacts,
    /// Who is typing in `room_id`: `users`.
    Typing,
    /// The session no longer works (logged out from another device).
    LoggedOut,
    /// A new message from another person: `room_id`, `title`, `body` (for a notification; `body` is
    /// empty if not decrypted yet).
    Message,
    /// The same about the newest unread message of a chat that came while there was no connection.
    Missed,
    /// The call in `room_id` started, changed (`call`) or ended (`call` is empty).
    Call,
    /// Participant `users[0]` did not answer the call `call_id`.
    CallDeclined,
    /// A call key arrived: `call_key`.
    CallKey,
    /// The "online" state of `users` changed (see `presence_of`).
    Presence,
    /// Own visibility settings changed (see `privacy`).
    Privacy,
    /// The list of own scheduled messages changed (in `room_id`).
    Scheduled,
    /// Own sticker packs changed (see `sticker_packs`).
    Stickers,
    /// The secret chat `room_id` (chat id) changed. A new invitation or message comes with `title`
    /// (the other person's name) and `body` (`open` or `msg`).
    Secret,
    /// The state of the direct file `room_id` (file id, see `p2p_transfer`) changed.
    P2p,
    /// The profile of `users` changed (name, avatar: see `avatar_of`).
    Profile,
    /// Pinned messages of `room_id` changed (see `pins`).
    Pins,
    /// The room `title` was deleted completely by `users[0]`.
    RoomDeleted,
    /// Messages of the room `room_id` were deleted: `body` holds their ids, one per line. Several
    /// deletions in a row come together.
    MessageDeleted,
    /// Suggestions to add a person to `room_id` changed (see `proposals`).
    Proposals,
    /// Personal app settings changed (see `client_pref`).
    ClientPrefs,
    /// A pack is being imported from Telegram by the link `room_id`: `title` is its name, `body` is
    /// how many stickers are done, `done/total`.
    StickerImport,
}

/// What has changed: the interface reads what it needs again.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ClientUpdate {
    pub kind: UpdateKind,
    pub room_id: Option<String>,
    pub users: Vec<String>,
    pub connection: Option<LinkState>,
    pub title: Option<String>,
    pub body: Option<String>,
    /// The first picture of a new message, if it may be seen before it is opened.
    pub picture: Option<Attachment>,
    /// The new message calls me.
    pub mention: Option<MentionKind>,
    /// The room is muted: only a mention may notify.
    pub muted: bool,
    pub call: Option<CallInfo>,
    pub call_id: Option<String>,
    pub call_key: Option<CallKey>,
}

impl ClientUpdate {
    pub fn of(kind: UpdateKind) -> Self {
        Self {
            kind,
            room_id: None,
            users: Vec::new(),
            connection: None,
            title: None,
            body: None,
            picture: None,
            mention: None,
            muted: false,
            call: None,
            call_id: None,
            call_key: None,
        }
    }

    pub fn connection(state: LinkState) -> Self {
        Self {
            connection: Some(state),
            ..Self::of(UpdateKind::Connection)
        }
    }

    pub fn timeline(room_id: &str) -> Self {
        Self {
            room_id: Some(room_id.to_owned()),
            ..Self::of(UpdateKind::Timeline)
        }
    }

    pub fn pins(room_id: &str) -> Self {
        Self {
            room_id: Some(room_id.to_owned()),
            ..Self::of(UpdateKind::Pins)
        }
    }

    pub fn message(room_id: &str, title: String, body: Option<String>) -> Self {
        Self {
            room_id: Some(room_id.to_owned()),
            title: Some(title),
            body,
            ..Self::of(UpdateKind::Message)
        }
    }

    pub fn typing(room_id: &str, users: Vec<String>) -> Self {
        Self {
            room_id: Some(room_id.to_owned()),
            users,
            ..Self::of(UpdateKind::Typing)
        }
    }
}

/// A device in a call.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CallMemberInfo {
    pub user: String,
    pub name: String,
    pub device_id: String,
    pub joined_at: i64,
    /// An admin turned their microphone off: they are silent and nobody hears them.
    pub muted: bool,
    /// This device is the one the client runs on.
    pub me: bool,
}

/// An ongoing call in a room.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CallInfo {
    pub call_id: String,
    pub room_id: String,
    pub started_by: String,
    pub started_at: i64,
    pub members: Vec<CallMemberInfo>,
}

/// Joining a call: state and connection to LiveKit.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct JoinedCall {
    pub call: CallInfo,
    pub url: String,
    pub livekit_room: String,
    pub token: String,
    /// Identity in LiveKit (`address|device`).
    pub identity: String,
}

/// Call key from a device that is in the call now.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CallKey {
    pub room_id: String,
    pub call_id: String,
    pub key: Vec<u8>,
    pub index: u8,
    pub sender: String,
    pub sender_device: String,
}

/// A person: address and display name.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Person {
    pub address: String,
    pub display_name: String,
    /// Birthday `MM-DD` from the profile, if the person set it.
    pub birthday: Option<String>,
    /// Name colour `#rrggbb`, if the person chose one.
    pub color: Option<String>,
    /// Asks not to show groups and servers in common to others.
    pub hide_common: bool,
}

/// A row of the chat list.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RoomItem {
    pub room_id: String,
    pub kind: RoomKind,
    /// Group name or the other person's name; empty for "Saved messages".
    pub title: String,
    pub peer: Option<String>,
    pub member_count: u32,
    pub unread: u32,
    pub my_role: Role,
    pub last: Option<LastMessage>,
    /// Pinned at the top of the list (in pinning order).
    pub pinned: bool,
    /// Kept from the previous address after a move: read only.
    pub archived: bool,
    /// The other person's account is deleted: read only.
    pub peer_deleted: bool,
    /// A direct chat somebody opened, but with nothing in it: the list does not show it.
    pub unused: bool,
    /// Notifications are off (now).
    pub muted: bool,
    /// Marked "unread" by hand.
    pub marked_unread: bool,
    /// There is an unread message that calls me.
    pub mentioned: bool,
    /// Mentions of me here do not notify.
    pub mentions_quiet: bool,
    /// The same for calls to everybody.
    pub group_mentions_quiet: bool,
    /// Picture of the group or server (`koksha-file://…`, see `download_avatar`).
    pub avatar: Option<String>,
    /// Whether I may invite to the server.
    pub can_invite: bool,
    /// Whether I may create channels on the server.
    pub can_create_channels: bool,
    /// How many suggestions to add a person are waiting (admins see it).
    pub proposals: u32,
    /// For a server channel: the server, whether voice, whether private, place in the list.
    pub channel: Option<ChannelInfo>,
}

/// A server with channels (spec 03 §3.9) and its channels in order.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpaceItem {
    pub space: RoomItem,
    pub channels: Vec<RoomItem>,
    /// Unread in all channels (muted ones do not count).
    pub unread: u32,
}

/// Invite to a server with channels: the code and a link to send.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpaceInviteLink {
    pub code: String,
    /// `https://<owning server>/join#space=…&code=…&name=…`.
    pub link: String,
}

/// An invite to a space in a message.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpaceInviteCard {
    pub space: String,
    pub code: String,
    /// The permission to read earlier messages (`join_space`).
    pub history: Option<String>,
    pub name: String,
    /// There is nothing but the link in the message.
    pub alone: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LastMessage {
    pub sender: String,
    pub sender_name: String,
    pub ts: i64,
    /// Text; `None` if not decrypted yet or not a message.
    pub text: Option<String>,
    pub kind: ItemKind,
    pub has_attachments: bool,
    /// A disappearing message: its text is not shown.
    pub disappearing: bool,
    /// A sticker (`text` is its emoji, if any).
    pub sticker: bool,
    /// My message.
    pub mine: bool,
    /// Someone has read my message.
    pub read: bool,
    /// Not a message (joining, a call, a new name): the whole timeline line.
    pub service: Option<TimelineItem>,
}

/// Kind of timeline line.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ItemKind {
    Message,
    /// Joining, leaving, removal, invitation (`member_*`).
    Member,
    RoomName,
    /// The picture of the group or server was changed.
    RoomAvatar,
    /// A call has ended (`call`).
    Call,
    /// No key: it will come later.
    Waiting,
    /// There is a key, but decryption failed.
    Undecryptable,
    Redacted,
    Unsupported,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SendState {
    Sent,
    Sending,
    Failed,
}

/// An attachment. `key` and `sha256` are needed for downloading and decryption.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Attachment {
    pub uri: String,
    pub name: String,
    pub mime: String,
    pub size: u64,
    pub key: String,
    pub sha256: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReactionGroup {
    pub key: String,
    pub count: u32,
    pub mine: bool,
    /// The first who reacted (up to three), for the avatars on the plate.
    pub users: Vec<ReactionUser>,
}

/// Who reacted.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReactionUser {
    pub address: String,
    pub name: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReplyPreview {
    pub event_id: String,
    pub sender_name: String,
    /// The quote (`quote`) or the beginning of the message without markup.
    pub text: Option<String>,
    /// `text` is a quote chosen by the person replying.
    pub quoted: bool,
    /// A reply to a disappearing message: its text is not shown.
    pub disappearing: bool,
    /// The message is deleted: nothing of it is left.
    pub deleted: bool,
    /// There is no text and there will be none soon: the message was written before I came or is
    /// not loaded.
    pub earlier: bool,
}

/// Forwarded: author and time of the original.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Forwarded {
    pub from: String,
    pub from_name: String,
    pub ts: i64,
}

/// A timeline line.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TimelineItem {
    /// Event id or, for an unsent one, `txn_id`.
    pub id: String,
    pub seq: i64,
    pub sender: String,
    pub sender_name: String,
    pub mine: bool,
    pub ts: i64,
    pub kind: ItemKind,
    /// Text as written (with markup markers), for editing.
    pub text: String,
    /// Text in formatted pieces, for display.
    pub spans: Vec<super::MarkupSpan>,
    pub reply: Option<ReplyPreview>,
    pub forwarded: Option<Forwarded>,
    pub attachments: Vec<Attachment>,
    pub edited: bool,
    pub reactions: Vec<ReactionGroup>,
    pub state: SendState,
    /// For `Member`: about whom and what (`join`, `leave`, `kick`, `invite`).
    pub member_user: Option<String>,
    pub member_name: Option<String>,
    pub membership: Option<String>,
    /// Someone has read my message (two ticks).
    pub read: bool,
    /// Disappearing: how many seconds after reading it disappears.
    pub ttl: Option<u32>,
    /// When it disappears (ms), if the timer is running.
    pub expires_at: Option<i64>,
    /// Sent without sound.
    pub silent: bool,
    /// A sticker message (the picture is in `attachments`).
    pub sticker: Option<StickerInfo>,
    /// Ids of YouTube clips from links in the text (for cards), in order.
    pub youtube: Vec<String>,
    /// An invite to a space from a link in the text.
    pub space_invite: Option<SpaceInviteCard>,
    /// A file for direct transfer (spec 03 §3.11), its state is `p2p_transfer`.
    pub p2p: Option<P2pFile>,
    /// Attachments under a spoiler: shown on a press.
    pub spoiler: bool,
    /// For `Call`: how the call ended.
    pub call: Option<CallLogItem>,
    /// Sent by an extension of the author: its name.
    pub via: Option<String>,
    /// The message calls me.
    pub mentions_me: bool,
}

/// How a message calls me.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MentionKind {
    /// By name.
    Me,
    /// With everybody.
    Group,
}

/// A call to many at once.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MentionGroup {
    /// Those who are online now and see the room.
    Online,
    /// All who have access to this channel.
    Here,
    /// All in the group or on the server.
    Everyone,
}

/// A person to mention: how I see the name and what goes into the text.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MentionPick {
    pub address: String,
    pub name: String,
    pub text: String,
}

/// Whom I may mention in a room.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct MentionList {
    pub people: Vec<MentionPick>,
    pub groups: Vec<MentionGroup>,
}

/// An ended call in the timeline.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CallLogItem {
    /// Who called.
    pub by: String,
    pub by_name: String,
    /// How long the conversation lasted, ms.
    pub duration: i64,
    /// Nobody answered.
    pub missed: bool,
    /// I called.
    pub mine: bool,
    /// I was in the call.
    pub attended: bool,
}

/// Who read the message and when.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReaderItem {
    pub address: String,
    pub name: String,
    /// `None`: read long ago, the time was not kept.
    pub at: Option<i64>,
}

/// Who reacted to the message, with what and when.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReactorItem {
    pub address: String,
    pub name: String,
    pub key: String,
    /// `None`: the time was not kept.
    pub at: Option<i64>,
}

/// A suggestion to add a person to a server or group.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ProposalItem {
    pub address: String,
    pub name: String,
    pub by: String,
    pub by_name: String,
    pub at: i64,
}

/// A personal invite: a friend signs up with the link and becomes a contact at once.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PersonalInviteLink {
    pub code: String,
    pub link: String,
    pub right: InviteRight,
}

/// How I may bring new people to the server.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InviteRight {
    /// Any number of people with the personal invite.
    Many,
    /// One person per one-time link.
    Once,
    /// The personal invite only makes contacts.
    None,
}

/// An unused link for one person.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OneTimeInviteLink {
    pub code: String,
    pub link: String,
    pub created_at: i64,
}

/// How the server is doing (for an admin). Sizes are in bytes.
#[derive(Debug, Clone, PartialEq)]
pub struct ServerLoad {
    pub uptime: u64,
    pub cpu: f32,
    pub mem_used: u64,
    pub mem_total: u64,
    pub mem_app: u64,
    pub disk_free: u64,
    pub disk_total: u64,
    pub uploads: u64,
    pub online: u32,
    pub in_calls: u32,
    pub users: u32,
    pub messages: u64,
}

/// A file passed directly between devices.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct P2pFile {
    pub id: String,
    pub name: String,
    pub mime: String,
    pub size: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum P2pState {
    /// The file is not on this device.
    Absent,
    /// Looking for someone to download from.
    Searching,
    /// Found, connecting to them.
    Connecting,
    /// Found, but the networks do not let the devices connect; tried again from time to time.
    Unreachable,
    Downloading,
    /// The download stopped with an error and can be started again.
    Failed,
    /// The file is here and is shared with others.
    Seeding,
    /// The file is here, sharing is off.
    Ready,
}

/// A directly transferred file on this device.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct P2pTransfer {
    pub state: P2pState,
    /// Bytes downloaded.
    pub done: u64,
    /// How many devices are exchanging it.
    pub peers: u32,
    /// Bytes per second now: coming while downloading, going while sharing.
    pub speed: u64,
    /// How the last connection went, for the journal.
    pub note: String,
    /// Where the finished file lies.
    pub path: Option<String>,
}

/// A timeline page: events in ascending order; `has_more` tells whether there are earlier ones.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TimelinePage {
    pub items: Vec<TimelineItem>,
    pub has_more: bool,
    /// Something written before I came is not shown yet: its keys are being asked for.
    pub closed: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ReportKind {
    Bug,
    Idea,
}

/// A report about an error or a suggestion (spec 03 §3.2.1).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Report {
    pub kind: ReportKind,
    pub text: String,
    /// Of the app.
    pub version: String,
    pub system: String,
    /// The time the journal covers.
    pub minutes: Option<u32>,
}

/// What I have done about a report.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ReportState {
    Waiting,
    Working,
    /// Done, and being checked.
    Checking,
    Postponed,
    Solved,
}

/// A report somebody has sent to me.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReportItem {
    /// Event id.
    pub id: String,
    pub sender: String,
    pub sender_name: String,
    pub ts: i64,
    pub report: Report,
    pub journal: Option<Attachment>,
    pub state: ReportState,
    /// Came after the list was last opened.
    pub fresh: bool,
}

/// What to look for in a chat; an empty field does not limit.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct MessageQuery {
    pub text: String,
    /// Address of the author.
    pub sender: Option<String>,
    /// Sent not earlier than this, ms.
    pub from: Option<i64>,
    /// Sent before this, ms.
    pub until: Option<i64>,
    /// Only in these chats (for the search in all of them).
    pub rooms: Option<Vec<String>>,
}

/// Found messages, the newest first.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MessageSearchPage {
    pub items: Vec<TimelineItem>,
    /// Where to go on from; `None`: the whole history has been looked through.
    pub next_before: Option<i64>,
}

/// A message found by the search in all chats.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FoundMessage {
    pub room_id: String,
    pub item: TimelineItem,
}

/// Messages found in all chats, the newest first.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FoundPage {
    pub items: Vec<FoundMessage>,
    /// Where to go on from; `None`: everything on the device has been looked through.
    pub next_before: Option<i64>,
}

/// A room member.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberItem {
    pub address: String,
    pub display_name: String,
    pub role: Role,
    pub active: bool,
    /// May invite without being an admin.
    pub can_invite: bool,
    /// May create channels without being an admin.
    pub can_create_channels: bool,
}

/// A contact request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RequestItem {
    pub id: String,
    pub person: Person,
    pub note: Option<String>,
    pub created_at: i64,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ContactsView {
    pub contacts: Vec<Person>,
    pub incoming: Vec<RequestItem>,
    pub outgoing: Vec<RequestItem>,
    pub blocked: Vec<Person>,
}

/// Whether a person is here now (spec 03 §3.8).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PresenceActivity {
    Online,
    /// Online but idle for long ("sleeping").
    Idle,
    Offline,
}

/// A status the person chose.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UserStatus {
    Online,
    Busy,
    Dnd,
    Invisible,
}

/// How a person is seen: "online", status, when last here.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PresenceInfo {
    pub user: String,
    pub activity: PresenceActivity,
    /// Only when online.
    pub status: Option<UserStatus>,
    /// Only when offline and the time is not hidden, ms.
    pub last_seen: Option<i64>,
    /// Online only from a phone.
    pub phone: bool,
}

/// To whom to show "online" and the last visit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ShowOnlineTo {
    All,
    Contacts,
    Nobody,
}

/// Own visibility settings (open fields of `prefs`).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrivacySettings {
    pub status: UserStatus,
    /// Until when the status is set, Unix ms; then it is [`UserStatus::Online`] again.
    pub status_until: Option<i64>,
    pub show_online: ShowOnlineTo,
    /// To whom to show always.
    pub show_online_allow: Vec<String>,
    /// Whether to show own read receipts to others.
    pub receipts: bool,
}

impl Default for PrivacySettings {
    fn default() -> Self {
        Self {
            status: UserStatus::Online,
            status_until: None,
            show_online: ShowOnlineTo::All,
            show_online_allow: Vec::new(),
            receipts: true,
        }
    }
}

/// How to send a message (spec 03 §3.4.2).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SendOptions {
    /// Without a notification for the recipient.
    pub silent: bool,
    /// Disappearing (direct chats only): seconds after reading, 1…86399.
    pub ttl: Option<u32>,
    /// Show attachments blurred until pressed.
    pub spoiler: bool,
}

/// An own scheduled message.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScheduledItem {
    pub id: String,
    pub room_id: String,
    pub send_at: i64,
    /// Text without markup; `None` if it cannot be decrypted (the key changed).
    pub text: Option<String>,
    pub has_attachments: bool,
}

/// A reference to a sticker pack (spec 03 §3.4.3). `own` ones can be edited.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StickerPackRef {
    pub uri: String,
    pub key: String,
    pub sha256: String,
    pub name: String,
    pub own: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Sticker {
    pub id: String,
    pub emoji: Option<String>,
    pub file: Attachment,
}

/// A whole pack.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StickerPack {
    pub pack: StickerPackRef,
    pub stickers: Vec<Sticker>,
    /// The Telegram set it was imported from.
    pub telegram: Option<String>,
}

/// A sticker in a message: which pack it is from (`added`: I already have the pack).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StickerInfo {
    pub pack: StickerPackRef,
    pub id: String,
    pub emoji: Option<String>,
    pub added: bool,
}

/// How an own file on the server is known.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ServerFileKind {
    /// An attachment of an own message.
    Message,
    /// A picture of an own sticker pack.
    Sticker,
    /// The file of an own sticker pack.
    StickerPack,
    /// The own avatar or a group picture.
    Avatar,
    /// Unknown (the message was deleted or is not on this device).
    Unknown,
}

/// An own upload on the home server (spec 03 §3.5).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerFile {
    pub uri: String,
    pub size: u64,
    pub created_at: i64,
    pub name: Option<String>,
    pub mime: Option<String>,
    pub room_id: Option<String>,
    pub kind: ServerFileKind,
}

/// Own uploads and space: `quota` is `None` if the server sets no limit.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerFiles {
    pub files: Vec<ServerFile>,
    pub used: u64,
    pub quota: Option<u64>,
}

/// A group or server in common with a person (person card).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CommonRoom {
    pub room_id: String,
    pub kind: RoomKind,
    pub title: String,
    pub avatar: Option<String>,
}

/// State of a secret chat.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SecretState {
    /// I invited, waiting for consent.
    Outgoing,
    /// I was invited.
    Incoming,
    Open,
    /// Closed (by the other person, by me or the connection was lost); there are no messages any
    /// more.
    Closed,
}

/// A secret chat in the list.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SecretChatItem {
    pub chat_id: String,
    pub peer: String,
    pub peer_name: String,
    pub state: SecretState,
    pub unread: u32,
    pub started_at: i64,
    /// Five emoji: the same on both sides means nobody reads the conversation.
    pub code: Vec<String>,
}

/// A secret chat message (in memory only).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SecretMessage {
    pub id: String,
    pub mine: bool,
    pub text: String,
    pub ts: i64,
    /// A file: lies on the server encrypted while the chat is open (see `secret_file`).
    pub file: Option<Attachment>,
    /// Disappears this many seconds after viewing.
    pub ttl: Option<u32>,
    /// When it disappears (after viewing), ms.
    pub expires_at: Option<i64>,
}
