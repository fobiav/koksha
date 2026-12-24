//! Recovery phrase, copy of account data, backup server, moving and restoring an account (spec 09).
//! The password and phrase never go to the server.

use koksha_proto::ErrorCode;
use koksha_proto::account::{
    AccountBackup, DeleteAccountRequest, MeResponse, SetBackupServerRequest,
};
use koksha_proto::auth::{
    KdfParams, LoginResponse, NewDevice, PreloginRequest, PreloginResponse, RecoverBeginRequest,
    RecoverBeginResponse, RecoverRequest, RecoverySetup, SetRecoveryRequest,
};
use koksha_proto::contacts::ContactsResponse;
use koksha_proto::encoding::{b64_decode, b64_encode};
use koksha_proto::migration::{
    AnnounceMoveRequest, MoveRecord, MovedRequest, RestoreBeginResponse, RestorePreloginRequest,
    RestoreProof,
};
use koksha_proto::room::{RoomKind, RoomState, RoomsResponse};
use koksha_proto::user::split_address;
use serde::{Deserialize, Serialize};

use super::discovery::resolve_server;
use super::flows::{
    crypto_err, device_name, endpoint, finish_login, now_ms, register_with, set_display_name,
    username,
};
use super::types::{
    AccountStatus, MoveOutcome, RegisterInput, RestoreSecret, RestoreSecretKind, ServerChoice,
    Session,
};
use crate::crypto::{
    SecretKey, account_data_key, aead, derive_password_keys, new_device_id, new_phrase,
    open_identity, phrase_keys, random_bytes, seal_identity,
};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{ApiClient, Http, Method};

/// How many groups to ask when moving to collect members' addresses.
const MOVE_ROOMS_MAX: usize = 200;

/// Copy of account data (spec 09 §9.2): what is needed to restore elsewhere.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct AccountData {
    pub contacts: Vec<String>,
    pub blocked: Vec<String>,
    pub rooms: Vec<RoomData>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RoomData {
    pub room_id: String,
    /// `dm`, `group` or `saved`.
    pub kind: String,
    pub name: Option<String>,
    pub members: Vec<String>,
}

impl AccountData {
    /// All addresses except the own one: whom to tell about the move.
    pub fn addresses(&self, me: &str) -> Vec<String> {
        let mut out: Vec<String> = self
            .contacts
            .iter()
            .chain(&self.blocked)
            .chain(self.rooms.iter().flat_map(|r| &r.members))
            .filter(|a| a.as_str() != me)
            .cloned()
            .collect();
        out.sort();
        out.dedup();
        out
    }
}

fn token(s: &Session) -> Option<&str> {
    Some(s.token.as_str())
}

/// `auth_secret` of the current password (the server has the salt).
pub async fn current_auth_secret(session: &Session, password: &str) -> CoreResult<[u8; 32]> {
    let (name, _) = split_address(&session.address)
        .ok_or_else(|| CoreError::new(CoreErrorKind::InvalidAddress, session.address.clone()))?;
    let pre: PreloginResponse = Http::shared()
        .json(
            Method::POST,
            endpoint(&session.api_url, "auth/prelogin")?,
            None,
            &PreloginRequest {
                username: name.to_owned(),
            },
        )
        .await?;
    let salt = b64_decode(&pre.salt).map_err(crypto_err)?;
    Ok(derive_password_keys(password, &salt, &pre.kdf)?.auth_secret)
}

pub async fn account_status(session: &Session) -> CoreResult<AccountStatus> {
    let me: MeResponse = Http::shared()
        .get_json(endpoint(&session.api_url, "me")?, token(session))
        .await?;
    Ok(AccountStatus {
        recovery: me.recovery,
        backup_server: me.backup_server.as_ref().map(|b| b.server.clone()),
        backup_synced_at: me.backup_server.and_then(|b| b.synced_at),
        backup_auto: me.backup_auto,
    })
}

/// Turn on (or replace) the recovery phrase. Returns 12 words to show the person once; they exist
/// nowhere else.
pub async fn enable_recovery(session: &Session, password: &str) -> CoreResult<String> {
    let auth = current_auth_secret(session, password).await?;
    let phrase = new_phrase();
    let keys = phrase_keys(&phrase)?;
    let identity = SecretKey::from_b64(&session.identity_key)?;
    Http::shared()
        .call(
            Method::PUT,
            endpoint(&session.api_url, "account/recovery")?,
            token(session),
            Some(&SetRecoveryRequest {
                auth_secret: b64_encode(&auth),
                recovery: Some(RecoverySetup {
                    recovery_auth: b64_encode(&keys.auth),
                    recovery_backup: seal_identity(&keys.key, &identity.seed())?,
                }),
            }),
        )
        .await?;
    Ok(phrase)
}

pub async fn disable_recovery(session: &Session, password: &str) -> CoreResult<()> {
    let auth = current_auth_secret(session, password).await?;
    Http::shared()
        .call(
            Method::PUT,
            endpoint(&session.api_url, "account/recovery")?,
            token(session),
            Some(&SetRecoveryRequest {
                auth_secret: b64_encode(&auth),
                recovery: None,
            }),
        )
        .await
}

/// Delete the account for good (spec 09 §9.5); `erase_messages`: with everything the person wrote.
pub async fn delete_account(
    session: &Session,
    password: &str,
    erase_messages: bool,
) -> CoreResult<()> {
    let auth = current_auth_secret(session, password).await?;
    Http::shared()
        .call(
            Method::POST,
            endpoint(&session.api_url, "account/delete")?,
            token(session),
            Some(&DeleteAccountRequest {
                auth_secret: b64_encode(&auth),
                erase_messages,
            }),
        )
        .await
}

/// A new password by the phrase: login on this device, previous sessions end.
pub async fn recover_with_phrase(
    login: &str,
    default_server: Option<String>,
    phrase: &str,
    new_password: &str,
    device: &str,
) -> CoreResult<Session> {
    let (name, domain) = match split_address(login.trim()) {
        Some((n, d)) => (n.to_owned(), d.to_owned()),
        None => (
            login.trim().to_owned(),
            default_server
                .ok_or_else(|| CoreError::new(CoreErrorKind::InvalidAddress, "no server"))?,
        ),
    };
    let name = username(&name)?;
    let server = resolve_server(&domain).await?;
    let keys = phrase_keys(phrase)?;
    let http = Http::shared();
    let begin: RecoverBeginResponse = http
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/recover/begin")?,
            None,
            &RecoverBeginRequest {
                username: name.clone(),
                recovery_auth: b64_encode(&keys.auth),
            },
        )
        .await?;
    let identity = SecretKey::from_seed(&open_identity(&keys.key, &begin.recovery_backup)?);

    let salt = random_bytes::<16>();
    let kdf = KdfParams::default();
    let pw = derive_password_keys(new_password, &salt, &kdf)?;
    let device_key = SecretKey::generate();
    let device_id = new_device_id();
    let device_name = device_name(device);
    let res: LoginResponse = http
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/recover")?,
            None,
            &RecoverRequest {
                username: name,
                recovery_auth: b64_encode(&keys.auth),
                new_salt: b64_encode(&salt),
                new_kdf: kdf,
                new_auth_secret: b64_encode(&pw.auth_secret),
                key_backup: seal_identity(&pw.backup_key, &identity.seed())?,
                device: NewDevice {
                    device_id: device_id.clone(),
                    name: device_name.clone(),
                },
            },
        )
        .await?;
    finish_login(
        &server.api_url,
        res,
        identity,
        device_key,
        device_id,
        device_name,
        &pw.backup_key,
    )
    .await
}

/// Choose a backup server (`None` gives it up).
pub async fn set_backup_server(session: &Session, server: Option<String>) -> CoreResult<()> {
    Http::shared()
        .call(
            Method::PUT,
            endpoint(&session.api_url, "account/backup_server")?,
            token(session),
            Some(&SetBackupServerRequest {
                server: server
                    .map(|s| s.trim().to_ascii_lowercase())
                    .filter(|s| !s.is_empty()),
                auto: false,
            }),
        )
        .await
}

/// Let the home server pick a backup server and replace it when needed.
pub async fn auto_backup_server(session: &Session) -> CoreResult<()> {
    Http::shared()
        .call(
            Method::PUT,
            endpoint(&session.api_url, "account/backup_server")?,
            token(session),
            Some(&SetBackupServerRequest {
                server: None,
                auto: true,
            }),
        )
        .await
}

// --- copy of account data -----------------------------------------------------

fn seal_data(session: &Session, data: &AccountData) -> CoreResult<String> {
    let identity = SecretKey::from_b64(&session.identity_key)?;
    let json = serde_json::to_vec(data).map_err(crypto_err)?;
    Ok(b64_encode(&aead::seal(
        &account_data_key(&identity.seed()),
        &json,
    )))
}

fn open_data(identity: &SecretKey, data: &str) -> CoreResult<AccountData> {
    let bytes = b64_decode(data).map_err(crypto_err)?;
    let plain = aead::open(&account_data_key(&identity.seed()), &bytes)?;
    serde_json::from_slice(&plain).map_err(crypto_err)
}

/// Collect a copy of the data from the account's server: contacts, blocks, rooms with members.
pub async fn collect_account_data(session: &Session) -> CoreResult<AccountData> {
    let http = Http::shared();
    let c: ContactsResponse = http
        .get_json(endpoint(&session.api_url, "contacts")?, token(session))
        .await?;
    let rooms: RoomsResponse = http
        .get_json(endpoint(&session.api_url, "rooms")?, token(session))
        .await?;
    let mut out = AccountData {
        contacts: c.contacts.into_iter().map(|c| c.user).collect(),
        blocked: c.blocked,
        rooms: Vec::new(),
    };
    for r in rooms.rooms.into_iter().take(MOVE_ROOMS_MAX) {
        let kind = match r.kind {
            RoomKind::Dm => "dm",
            RoomKind::Group => "group",
            RoomKind::Saved => "saved",
            // Servers with channels move with the owner's server, not with a person.
            RoomKind::Space | RoomKind::Channel => continue,
        };
        let members = match r.kind {
            RoomKind::Group => {
                let api = ApiClient::new(&session.api_url, &session.token)?;
                let st: RoomState = api.get(&["rooms", &r.room_id], &[]).await?;
                st.members.into_iter().map(|m| m.user).collect()
            }
            _ => r.peer.into_iter().collect(),
        };
        out.rooms.push(RoomData {
            room_id: r.room_id,
            kind: kind.to_owned(),
            name: r.name,
            members,
        });
    }
    Ok(out)
}

/// Put the copy of the data on the own server (from there it also goes to the backup one).
pub async fn upload_account_data(session: &Session, data: &AccountData) -> CoreResult<()> {
    Http::shared()
        .call(
            Method::PUT,
            endpoint(&session.api_url, "account/backup")?,
            token(session),
            Some(&AccountBackup {
                version: now_ms(),
                data: seal_data(session, data)?,
            }),
        )
        .await
}

/// Collect and put the copy of the data.
pub async fn backup_account_data(session: &Session) -> CoreResult<()> {
    let data = collect_account_data(session).await?;
    upload_account_data(session, &data).await
}

// --- moving ---------------------------------------------------------------------

/// Move to another server: a new address with the same identity key, a record of the move for the
/// old and the new server, announcement to contacts.
pub async fn move_to(
    old: &Session,
    server: ServerChoice,
    new_username: &str,
    password: &str,
    invite: Option<String>,
    device: &str,
) -> CoreResult<MoveOutcome> {
    // Addresses, while the old server still gives them.
    let data = collect_account_data(old).await?;
    let identity = SecretKey::from_b64(&old.identity_key)?;
    let new = register_with(
        RegisterInput {
            server,
            username: new_username.to_owned(),
            password: password.to_owned(),
            invite,
            device_name: device.to_owned(),
        },
        Some(identity.clone()),
        None,
    )
    .await?;
    let new = set_display_name(&new, &old.display_name)
        .await
        .unwrap_or(new);
    let record = MoveRecord::signed(&old.address, &new.address, now_ms(), identity.signing())
        .map_err(crypto_err)?;
    let old_server_notified = announce_move(Some(old), &new, &record, &data).await?;
    upload_account_data(&new, &data).await?;
    Ok(MoveOutcome {
        session: new,
        old_server_notified,
    })
}

/// The record goes to the new server, to the old one (if `old` is given and responds), then it is
/// announced.
async fn announce_move(
    old: Option<&Session>,
    new: &Session,
    record: &MoveRecord,
    data: &AccountData,
) -> CoreResult<bool> {
    let http = Http::shared();
    let req = MovedRequest {
        record: record.clone(),
    };
    http.call(
        Method::PUT,
        endpoint(&new.api_url, "account/moved_from")?,
        token(new),
        Some(&req),
    )
    .await?;
    let mut old_notified = false;
    if let Some(old) = old {
        match http
            .call(
                Method::PUT,
                endpoint(&old.api_url, "account/moved")?,
                token(old),
                Some(&req),
            )
            .await
        {
            Ok(()) => old_notified = true,
            Err(e) if e.kind == CoreErrorKind::Network => {}
            Err(e) if e.api_code == Some(ErrorCode::Gone) => old_notified = true,
            Err(e) => return Err(e),
        }
    }
    http.call(
        Method::POST,
        endpoint(&new.api_url, "account/announce_move")?,
        token(new),
        Some(&AnnounceMoveRequest {
            record: record.clone(),
            notify: data.addresses(&record.from),
        }),
    )
    .await?;
    Ok(old_notified)
}

// --- restoring on the backup server --------------------------------------------

/// Restore the account on the backup server when the home one is gone: a new address on that
/// server, the same identity key, the move and announcement to contacts.
pub async fn restore_on(
    server: ServerChoice,
    old_address: &str,
    secret: RestoreSecret,
    new_username: &str,
    new_password: &str,
    device: &str,
) -> CoreResult<Session> {
    let http = Http::shared();
    let old_address = old_address.trim().to_ascii_lowercase();
    let (proof, unlock_key) = match secret.kind {
        RestoreSecretKind::Password => {
            let password = &secret.secret;
            let pre: PreloginResponse = http
                .json(
                    Method::POST,
                    endpoint(&server.api_url, "auth/restore/prelogin")?,
                    None,
                    &RestorePreloginRequest {
                        user: old_address.clone(),
                    },
                )
                .await?;
            let salt = b64_decode(&pre.salt).map_err(crypto_err)?;
            let keys = derive_password_keys(password, &salt, &pre.kdf)?;
            let proof = RestoreProof {
                user: old_address.clone(),
                auth_secret: Some(b64_encode(&keys.auth_secret)),
                recovery_auth: None,
            };
            (proof, keys.backup_key)
        }
        RestoreSecretKind::Phrase => {
            let keys = phrase_keys(&secret.secret)?;
            let proof = RestoreProof {
                user: old_address.clone(),
                auth_secret: None,
                recovery_auth: Some(b64_encode(&keys.auth)),
            };
            (proof, keys.key)
        }
    };
    let begin: RestoreBeginResponse = http
        .json(
            Method::POST,
            endpoint(&server.api_url, "auth/restore/begin")?,
            None,
            &proof,
        )
        .await?;
    let sealed = begin
        .key_backup
        .or(begin.recovery_backup)
        .ok_or_else(|| CoreError::new(CoreErrorKind::Crypto, "the copy has no key"))?;
    let identity = SecretKey::from_seed(&open_identity(&unlock_key, &sealed)?);
    begin.profile.verify().map_err(crypto_err)?;
    if identity.public() != begin.profile.identity_key {
        return Err(CoreError::new(
            CoreErrorKind::Crypto,
            "the key copy does not match the profile",
        ));
    }
    let data = match &begin.backup {
        Some(b) => open_data(&identity, &b.data)?,
        None => AccountData::default(),
    };

    let new = register_with(
        RegisterInput {
            server,
            username: new_username.to_owned(),
            password: new_password.to_owned(),
            invite: None,
            device_name: device.to_owned(),
        },
        Some(identity.clone()),
        Some(proof),
    )
    .await?;
    let new = set_display_name(&new, &begin.profile.display_name)
        .await
        .unwrap_or(new);
    let record = MoveRecord::signed(&old_address, &new.address, now_ms(), identity.signing())
        .map_err(crypto_err)?;
    announce_move(None, &new, &record, &data).await?;
    upload_account_data(&new, &data).await?;
    Ok(new)
}
