//! Accounts for the interface: choosing a server, sign-up, login, logout.

use flutter_rust_bridge::frb;
pub use koksha_proto::discovery::RegistrationMode;

use crate::account::{self as core};
pub use crate::account::{
    AccountStatus, DeviceSession, InviteLink, LoginInput, MoveOutcome, MyProfile, NameStyle, Names,
    RegisterInput, RestoreSecret, RestoreSecretKind, ServerChoice, Session, SpaceCode,
};
use crate::error::CoreError;

#[frb(mirror(RegistrationMode))]
pub enum _RegistrationMode {
    Open,
    Invite,
    Closed,
}

// `ServerChoice`, `Session`, `RegisterInput`, `LoginInput` are described in
// `crate::account::types`; the bridge takes them from there (the module is public).

/// Default servers for sign-up.
#[frb(sync)]
pub fn seed_servers() -> Vec<String> {
    core::SEED_SERVERS.iter().map(|s| (*s).to_owned()).collect()
}

/// Default name of this device (seen in the list of sessions).
#[frb(sync)]
pub fn default_device_name() -> String {
    match std::env::consts::OS {
        "windows" => "Windows",
        "android" => "Android",
        "linux" => "Linux",
        "macos" => "macOS",
        "ios" => "iOS",
        other => other,
    }
    .to_owned()
}

/// The first available server from the default list.
pub async fn pick_server() -> Result<ServerChoice, CoreError> {
    core::pick_server(core::SEED_SERVERS).await
}

/// Server address and code from an invite link; `None` if it is not a link.
#[frb(sync)]
pub fn parse_invite_link(text: String) -> Option<InviteLink> {
    core::parse_invite(&text)
}

/// A server by the domain or address the person typed.
pub async fn resolve_server(input: String) -> Result<ServerChoice, CoreError> {
    core::resolve_server(&input).await
}

pub async fn register(input: RegisterInput) -> Result<Session, CoreError> {
    core::register(input).await
}

pub async fn login(input: LoginInput) -> Result<Session, CoreError> {
    core::login(input).await
}

pub async fn logout(session: Session) -> Result<(), CoreError> {
    core::logout(&session).await
}

/// The own birthday from the profile (`MM-DD`).
pub async fn birthday(session: Session) -> Result<Option<String>, CoreError> {
    core::birthday(&session).await
}

/// Set (`MM-DD`) or remove (`None`) the birthday.
pub async fn set_birthday(session: Session, birthday: Option<String>) -> Result<(), CoreError> {
    core::set_birthday(&session, birthday).await
}

/// Set (PNG, JPEG or WebP up to 1 MB) or remove (`None`) the own avatar.
pub async fn set_avatar(session: Session, image: Option<Vec<u8>>) -> Result<(), CoreError> {
    core::set_avatar(&session, image).await
}

/// Own things in the profile: name colour, first and last name, whether I am a server admin.
pub async fn my_profile(session: Session) -> Result<MyProfile, CoreError> {
    core::my_profile(&session).await
}

/// Name colour `#rrggbb` (`None` for the usual one).
pub async fn set_name_color(session: Session, color: Option<String>) -> Result<(), CoreError> {
    core::set_name_color(&session, color).await
}

/// Whether to ask not to show groups and servers in common to others.
pub async fn set_hide_common(session: Session, enabled: bool) -> Result<(), CoreError> {
    core::set_hide_common(&session, enabled).await
}

/// Save the nickname, first and last name and how they are shown. Returns the session with the new
/// name.
pub async fn set_names(session: Session, names: Names) -> Result<Session, CoreError> {
    core::set_names(&session, &names).await
}

/// The name others will see.
#[frb(sync)]
pub fn compose_name(names: Names) -> String {
    core::compose_name(&names)
}

/// Whether this account can be found by name (from other servers too).
pub async fn discoverable(session: Session) -> Result<bool, CoreError> {
    core::discoverable(&session).await
}

/// Allow or forbid search by name.
pub async fn set_discoverable(session: Session, enabled: bool) -> Result<(), CoreError> {
    core::set_discoverable(&session, enabled).await
}

/// Devices where the account is open, this one first.
pub async fn devices(session: Session) -> Result<Vec<DeviceSession>, CoreError> {
    core::devices(&session).await
}

/// Log out on other devices by the ids from [`devices`].
pub async fn end_devices(session: Session, ids: Vec<String>) -> Result<(), CoreError> {
    core::end_devices(&session, &ids).await
}

// --- recovery and moving (spec 09) ---

/// Recovery phrase and backup server of the account.
pub async fn account_status(session: Session) -> Result<AccountStatus, CoreError> {
    core::account_status(&session).await
}

/// Turn on or replace the recovery phrase. Returns 12 words to be shown once.
pub async fn enable_recovery(session: Session, password: String) -> Result<String, CoreError> {
    core::enable_recovery(&session, &password).await
}

pub async fn disable_recovery(session: Session, password: String) -> Result<(), CoreError> {
    core::disable_recovery(&session, &password).await
}

/// Delete the account for good, possibly with all its messages.
pub async fn delete_account(
    session: Session,
    password: String,
    erase_messages: bool,
) -> Result<(), CoreError> {
    core::delete_account(&session, &password, erase_messages).await
}

/// "Forgot password?": a new password by the phrase and login on this device.
pub async fn recover_with_phrase(
    login: String,
    default_server: Option<String>,
    phrase: String,
    new_password: String,
    device_name: String,
) -> Result<Session, CoreError> {
    core::recover_with_phrase(&login, default_server, &phrase, &new_password, &device_name).await
}

/// Choose a backup server (`None` gives it up).
pub async fn set_backup_server(session: Session, server: Option<String>) -> Result<(), CoreError> {
    core::set_backup_server(&session, server).await
}

/// Let the home server pick a backup server by itself.
pub async fn auto_backup_server(session: Session) -> Result<(), CoreError> {
    core::auto_backup_server(&session).await
}

/// After a move: keep conversations of the old address readable on this device.
pub async fn keep_history(old: Session, new: Session, data_dir: String) -> Result<(), CoreError> {
    crate::client::keep_history(&old, &new, std::path::Path::new(&data_dir))
}

/// Refresh the encrypted copy of account data (contacts, blocks, rooms).
pub async fn backup_account_data(session: Session) -> Result<(), CoreError> {
    core::backup_account_data(&session).await
}

/// Move to another server with the same identity key.
pub async fn move_account(
    old: Session,
    server: ServerChoice,
    new_username: String,
    password: String,
    invite: Option<String>,
    device_name: String,
) -> Result<MoveOutcome, CoreError> {
    core::move_to(&old, server, &new_username, &password, invite, &device_name).await
}

/// Restore the account on the backup server when the home one is gone.
pub async fn restore_account(
    server: ServerChoice,
    old_address: String,
    secret: RestoreSecret,
    new_username: String,
    new_password: String,
    device_name: String,
) -> Result<Session, CoreError> {
    core::restore_on(
        server,
        &old_address,
        secret,
        &new_username,
        &new_password,
        &device_name,
    )
    .await
}
