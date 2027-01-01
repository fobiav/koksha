//! Account data the interface sees.

use koksha_proto::discovery::RegistrationMode;

/// A server where one can sign up or log in.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerChoice {
    /// API address (`https://host/`).
    pub api_url: String,
    /// Domain in addresses (`name@domain`).
    pub domain: String,
    pub registration: RegistrationMode,
}

/// An invite link split into the server address and the code (spec 10 §10.5).
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InviteLink {
    /// Server address (`https://host` or `http://192.168.1.5:3000`).
    pub server: String,
    pub invite: String,
    /// Invite to a server with channels (spec 03 §3.9), if the link has one.
    pub space: Option<SpaceCode>,
    /// Whose personal invite it is (address), if the link has it.
    pub from: Option<String>,
}

/// What the name others see is made of.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NameStyle {
    /// Only the nickname.
    Nickname,
    /// First name, nickname in quotes, last name.
    Between,
    /// First and last name.
    Full,
    /// The nickname and the full name in brackets.
    NicknameFull,
    /// Only the first name.
    First,
}

/// How a person is named; people are found in search by the first and last name.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Names {
    pub nickname: String,
    pub first: String,
    pub last: String,
    pub style: NameStyle,
}

/// Own things in the profile and open settings.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MyProfile {
    /// Address of the picture (`koksha-file://…`).
    pub avatar: Option<String>,
    pub color: Option<String>,
    pub hide_common: bool,
    pub names: Names,
    /// Admin of the home server.
    pub admin: bool,
}

/// A server with channels and an invite code to it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpaceCode {
    /// Name of the space, if the link has it.
    pub name: Option<String>,
    /// `room_id` of the server with channels.
    pub space: String,
    pub code: String,
    /// The permission of the inviter to read what was written before (spec 05 §5.3.2).
    pub history: Option<String>,
}

/// A logged-in account with all secrets of the device.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Session {
    /// `name@domain`.
    pub address: String,
    pub display_name: String,
    pub api_url: String,
    pub token: String,
    pub device_id: String,
    /// Secret of the identity key (base64url).
    pub identity_key: String,
    /// Secret of the device signing key (base64url).
    pub device_key: String,
    /// Backup key from the password (base64url): encrypts the copy of room keys.
    pub backup_key: String,
}

/// Sign-up: two required fields and optional ones.
#[derive(Debug, Clone)]
pub struct RegisterInput {
    pub server: ServerChoice,
    pub username: String,
    pub password: String,
    pub invite: Option<String>,
    pub device_name: String,
}

/// Login: a name (or full address) and a password.
#[derive(Debug, Clone)]
pub struct LoginInput {
    /// `name@domain` or just `name`, then the server comes from `server`.
    pub login: String,
    pub password: String,
    /// Default server for a name without a domain.
    pub server: Option<String>,
    pub device_name: String,
}

/// A device where the account is open.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DeviceSession {
    pub id: String,
    pub name: String,
    /// When it was last seen (ms); the server notes it every few minutes.
    pub last_seen: i64,
    /// This device.
    pub current: bool,
}

/// What is turned on for the account.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AccountStatus {
    /// There is a recovery phrase.
    pub recovery: bool,
    /// The backup server and when a copy last reached it (ms).
    pub backup_server: Option<String>,
    pub backup_synced_at: Option<i64>,
    /// The backup server is assigned and replaced by the home server itself;
    /// `false` — the user picked it or gave it up.
    pub backup_auto: bool,
}

/// Result of a move.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MoveOutcome {
    /// The new account.
    pub session: Session,
    /// The old server accepted the record (if not, it is unavailable; the new server announced the
    /// record to contacts).
    pub old_server_notified: bool,
}

/// How to prove that the account is yours when restoring on the backup server.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RestoreSecretKind {
    /// Password of the old account.
    Password,
    /// The 12-word recovery phrase.
    Phrase,
}

#[derive(Debug, Clone)]
pub struct RestoreSecret {
    pub kind: RestoreSecretKind,
    pub secret: String,
}
