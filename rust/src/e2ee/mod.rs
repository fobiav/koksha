//! End-to-end encryption (spec 05) on vodozemac: the only place where the client encrypts and
//! decrypts messages.
//!
//! - device keys and one-time keys are published on the server;
//! - Olm is for service messages between devices (passing room keys);
//! - Megolm is for messages in rooms, each sender has their own session;
//! - the backup of incoming session keys is encrypted with a key from the password and kept on the
//!   server, so that a new device can read the history.

mod backup;
mod devices;
mod keys;
mod olm;

use std::sync::{Arc, Mutex, MutexGuard};

use koksha_proto::call::{CALL_KEY_TYPE, CallKeyContent};
use koksha_proto::keys::{DeviceKeys, OneTimeKey, OneTimeKeysCount, OneTimeKeysUpload};
use koksha_proto::room::RoomEvent;
use koksha_proto::signing::sign_object;
use serde_json::{Value, json};
use vodozemac::megolm::{
    ExportedSessionKey, GroupSession, GroupSessionPickle, InboundGroupSession,
    InboundGroupSessionPickle, MegolmMessage, SessionConfig as MegolmConfig, SessionKey,
};
use vodozemac::olm::{Account, AccountPickle};

use crate::crypto::SecretKey;
use crate::crypto::aead::subkey;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{ApiClient, Method};
use crate::store::{DeviceRow, InboundRow, OutboundRow, Store, now_ms};

pub use keys::{curve_from_str, curve_to_str, ed_to_str};

pub const MEGOLM: &str = "megolm.v1";
pub const OLM: &str = "olm.v1";
/// How many one-time keys to keep on the server.
const ONE_TIME_TARGET: u32 = 50;
/// Changing the outgoing session: once a week or every 100 messages (spec 05 §5.3).
const ROTATE_MS: i64 = 7 * 24 * 3600 * 1000;
const ROTATE_MSGS: i64 = 100;
const PUBLISHED: &str = "olm.published";

/// Who we are: address, device, keys.
pub struct Identity {
    pub user: String,
    pub device_id: String,
    pub device_key: SecretKey,
    pub backup_key: [u8; 32],
}

pub struct Machine {
    store: Arc<Store>,
    api: ApiClient,
    me: Identity,
    /// From the password, changes with it.
    backup_key: Mutex<[u8; 32]>,
    account: Mutex<Account>,
    /// Serialises network steps of encryption (handing out keys, Olm sessions).
    flow: tokio::sync::Mutex<()>,
}

fn crypto_err(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Crypto, e.to_string())
}

impl Machine {
    /// Loads the Olm account from the database or creates a new one.
    pub fn load(store: Arc<Store>, api: ApiClient, me: Identity) -> CoreResult<Self> {
        let account = match store.olm_account()? {
            Some(p) => Account::from_pickle(
                AccountPickle::from_encrypted(&p, store.pickle_key()).map_err(crypto_err)?,
            ),
            None => {
                let a = Account::new();
                store.save_olm_account(&a.pickle().encrypt(store.pickle_key()))?;
                a
            }
        };
        Ok(Self {
            store,
            api,
            backup_key: Mutex::new(me.backup_key),
            me,
            account: Mutex::new(account),
            flow: tokio::sync::Mutex::new(()),
        })
    }

    fn account(&self) -> MutexGuard<'_, Account> {
        self.account.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn save_account(&self, a: &Account) -> CoreResult<()> {
        self.store
            .save_olm_account(&a.pickle().encrypt(self.store.pickle_key()))
    }

    pub fn user(&self) -> &str {
        &self.me.user
    }

    pub fn device_id(&self) -> &str {
        &self.me.device_id
    }

    pub fn curve_key(&self) -> String {
        curve_to_str(&self.account().curve25519_key())
    }

    pub fn ed_key(&self) -> String {
        ed_to_str(&self.account().ed25519_key())
    }

    fn room_backup_key(&self) -> [u8; 32] {
        let key = self.backup_key.lock().unwrap_or_else(|e| e.into_inner());
        subkey(&key, "koksha room keys")
    }

    /// The password has changed: the whole backup is to be sent again under the new key.
    pub fn set_backup_key(&self, key: [u8; 32]) -> CoreResult<()> {
        *self.backup_key.lock().unwrap_or_else(|e| e.into_inner()) = key;
        self.store.mark_none_backed_up()
    }

    // --- publishing keys ------------------------------------------------

    /// Publishes the device keys (once) and replenishes one-time keys.
    pub async fn publish_keys(&self) -> CoreResult<()> {
        let curve = self.curve_key();
        if self.store.kv_get(PUBLISHED)?.as_deref() != Some(curve.as_bytes()) {
            let mut keys = DeviceKeys {
                user: self.me.user.clone(),
                device_id: self.me.device_id.clone(),
                curve25519: curve.clone(),
                ed25519: self.ed_key(),
                signature: String::new(),
            };
            keys.signature =
                sign_object(&keys, self.me.device_key.signing()).map_err(crypto_err)?;
            self.api
                .call(Method::PUT, &["keys", "device"], Some(&keys))
                .await?;
            self.store.kv_set(PUBLISHED, curve.as_bytes())?;
            self.upload_one_time_keys(0, true).await?;
        }
        Ok(())
    }

    /// Tops one-time keys up to [`ONE_TIME_TARGET`]. `with_fallback`: a new fallback key as well.
    pub async fn upload_one_time_keys(
        &self,
        on_server: u32,
        with_fallback: bool,
    ) -> CoreResult<()> {
        let need = ONE_TIME_TARGET.saturating_sub(on_server) as usize;
        let upload = {
            let mut a = self.account();
            if need > 0 {
                a.generate_one_time_keys(need);
            }
            if with_fallback {
                a.generate_fallback_key();
            }
            let keys = a
                .one_time_keys()
                .iter()
                .map(|(id, k)| OneTimeKey {
                    key_id: keys::key_id(id),
                    key: curve_to_str(k),
                })
                .collect();
            let fallback = with_fallback
                .then(|| a.fallback_key().into_iter().next())
                .flatten()
                .map(|(id, k)| OneTimeKey {
                    key_id: keys::key_id(&id),
                    key: curve_to_str(&k),
                });
            self.save_account(&a)?;
            OneTimeKeysUpload { keys, fallback }
        };
        if upload.keys.is_empty() && upload.fallback.is_none() {
            return Ok(());
        }
        let _: OneTimeKeysCount = self
            .api
            .send(Method::POST, &["keys", "one-time"], &upload)
            .await?;
        let a = &mut *self.account();
        a.mark_keys_as_published();
        self.save_account(a)
    }

    // --- Megolm -----------------------------------------------------------

    /// Encrypts an event for a room. First hands the session key to all devices of `members` that
    /// do not have it yet.
    pub async fn encrypt_room(
        &self,
        room_id: &str,
        members: &[String],
        inner: &Value,
    ) -> CoreResult<Value> {
        let _flow = self.flow.lock().await;
        let targets = self.devices_for(members).await?;
        let target_ids: Vec<String> = targets
            .iter()
            .map(|d| format!("{}|{}", d.user, d.device_id))
            .collect();

        let mut out = match self.store.outbound_session(room_id)? {
            // A device that left must not read new messages: a new session.
            Some(o)
                if now_ms() - o.created_at < ROTATE_MS
                    && o.messages < ROTATE_MSGS
                    && o.shared.iter().all(|s| target_ids.contains(s)) =>
            {
                o
            }
            _ => self.new_outbound(room_id)?,
        };
        let mut session = GroupSession::from_pickle(
            GroupSessionPickle::from_encrypted(&out.pickle, self.store.pickle_key())
                .map_err(crypto_err)?,
        );

        let missing: Vec<_> = targets
            .into_iter()
            .filter(|d| !out.shared.contains(&format!("{}|{}", d.user, d.device_id)))
            .collect();
        if !missing.is_empty() {
            let payload = json!({
                "room_id": room_id,
                "session_id": session.session_id(),
                "session_key": session.session_key().to_base64(),
            });
            let delivered = self.send_olm(&missing, "room_key", &payload).await?;
            out.shared.extend(delivered);
        }

        let plaintext = serde_json::to_vec(inner).map_err(crypto_err)?;
        let msg = session.encrypt(&plaintext);
        out.messages += 1;
        out.pickle = session.pickle().encrypt(self.store.pickle_key());
        self.store.save_outbound_session(room_id, &out)?;
        Ok(json!({
            "algorithm": MEGOLM,
            "sender_device": self.me.device_id,
            "session_id": session.session_id(),
            "ciphertext": msg.to_base64(),
        }))
    }

    /// A new outgoing session; its key is saved as an incoming one at once, to read own messages
    /// (and on other own devices, through the backup).
    fn new_outbound(&self, room_id: &str) -> CoreResult<OutboundRow> {
        let session = GroupSession::new(MegolmConfig::version_1());
        let inbound = InboundGroupSession::new(&session.session_key(), MegolmConfig::version_1());
        self.store.save_inbound_session(
            &InboundRow {
                session_id: session.session_id(),
                room_id: room_id.to_owned(),
                sender: self.me.user.clone(),
                sender_device: self.me.device_id.clone(),
                pickle: inbound.pickle().encrypt(self.store.pickle_key()),
            },
            false,
        )?;
        Ok(OutboundRow {
            pickle: session.pickle().encrypt(self.store.pickle_key()),
            created_at: now_ms(),
            messages: 0,
            shared: Vec::new(),
        })
    }

    /// Decrypts a room event. `Ok(None)`: no session key yet (it will come over Olm or from the
    /// backup). Returns `{type, content}`.
    pub fn decrypt_room(&self, ev: &RoomEvent) -> CoreResult<Option<Value>> {
        let (session_id, ciphertext, sender_device) = megolm_parts(&ev.content)?;
        let Some(row) = self.store.inbound_session(&session_id)? else {
            return Ok(None);
        };
        // The session belongs to the sender and the room, otherwise it is a forgery.
        if row.room_id != ev.room_id
            || row.sender != ev.sender
            || row.sender_device != sender_device
        {
            return Err(crypto_err("the session key does not belong to the sender"));
        }
        let mut s = self.inbound(&row)?;
        let msg = MegolmMessage::from_base64(&ciphertext).map_err(crypto_err)?;
        // The key opens only later messages of the session: an earlier one may still come.
        if msg.message_index() < s.first_known_index() {
            return Ok(None);
        }
        let plain = s.decrypt(&msg).map_err(crypto_err)?;
        let inner: Value = serde_json::from_slice(&plain.plaintext).map_err(crypto_err)?;
        Ok(Some(inner))
    }

    /// Whether the key of a room session is known.
    pub fn has_session(&self, session_id: &str) -> CoreResult<bool> {
        Ok(self.store.inbound_session(session_id)?.is_some())
    }

    /// The key of an own session that opens this encrypted content and what follows it, but
    /// nothing before.
    pub fn export_from(&self, content: &Value) -> CoreResult<Option<String>> {
        let (session_id, ciphertext, _) = megolm_parts(content)?;
        let Some(row) = self.store.inbound_session(&session_id)? else {
            return Ok(None);
        };
        let mut s = self.inbound(&row)?;
        let index = MegolmMessage::from_base64(&ciphertext)
            .map_err(crypto_err)?
            .message_index();
        Ok(s.export_at(index).map(|k| k.to_base64()))
    }

    /// The whole of a session this device has, for another member of the room.
    pub fn export_session(&self, session_id: &str, room_id: &str) -> CoreResult<Option<String>> {
        let Some(row) = self.store.inbound_session(session_id)? else {
            return Ok(None);
        };
        if row.room_id != room_id {
            return Ok(None);
        }
        let s = self.inbound(&row)?;
        Ok(Some(s.export_at_first_known_index().to_base64()))
    }

    /// Saves a session given by another member. `false`: it opens nothing new.
    pub fn import_session(
        &self,
        room_id: &str,
        session_id: &str,
        sender: &str,
        sender_device: &str,
        key: &str,
    ) -> CoreResult<bool> {
        let key = ExportedSessionKey::from_base64(key).map_err(crypto_err)?;
        let mut s = InboundGroupSession::import(&key, MegolmConfig::version_1());
        if s.session_id() != session_id {
            return Err(crypto_err("the session id does not match the key"));
        }
        if let Some(old) = self.store.inbound_session(session_id)? {
            let mut had = self.inbound(&old)?;
            if s.first_known_index() >= had.first_known_index() {
                return Ok(false);
            }
            // Both have to be parts of one session.
            s = had
                .merge(&mut s)
                .ok_or_else(|| crypto_err("another session with the same id"))?;
        }
        self.store.save_inbound_session(
            &InboundRow {
                session_id: session_id.to_owned(),
                room_id: room_id.to_owned(),
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                pickle: s.pickle().encrypt(self.store.pickle_key()),
            },
            false,
        )?;
        Ok(true)
    }

    fn inbound(&self, row: &InboundRow) -> CoreResult<InboundGroupSession> {
        Ok(InboundGroupSession::from_pickle(
            InboundGroupSessionPickle::from_encrypted(&row.pickle, self.store.pickle_key())
                .map_err(crypto_err)?,
        ))
    }

    /// Saves a room key that came over Olm. Returns the session id.
    fn accept_room_key(
        &self,
        sender: &str,
        sender_device: &str,
        content: &Value,
        shared: bool,
    ) -> CoreResult<String> {
        let field = |k: &str| {
            content
                .get(k)
                .and_then(Value::as_str)
                .ok_or_else(|| crypto_err(format!("room_key: no {k}")))
        };
        let (room_id, session_id) = (field("room_id")?, field("session_id")?);
        let key = field("session_key")?;
        // A key given on request opens the session from the needed message on, not from its start.
        let s = if shared {
            let key = ExportedSessionKey::from_base64(key).map_err(crypto_err)?;
            InboundGroupSession::import(&key, MegolmConfig::version_1())
        } else {
            let key = SessionKey::from_base64(key).map_err(crypto_err)?;
            InboundGroupSession::new(&key, MegolmConfig::version_1())
        };
        if s.session_id() != session_id {
            return Err(crypto_err(
                "room_key: the session id does not match the key",
            ));
        }
        if let Some(old) = self.store.inbound_session(session_id)? {
            if old.sender != sender || old.sender_device != sender_device {
                return Err(crypto_err(
                    "room_key: the session already belongs to another device",
                ));
            }
            return Ok(session_id.to_owned());
        }
        self.store.save_inbound_session(
            &InboundRow {
                session_id: session_id.to_owned(),
                room_id: room_id.to_owned(),
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                pickle: s.pickle().encrypt(self.store.pickle_key()),
            },
            false,
        )?;
        Ok(session_id.to_owned())
    }

    /// Handles `to_device`: a room key is saved here, a call key is passed up (the interface
    /// applies it).
    pub async fn handle_to_device(
        &self,
        sender: &str,
        sender_device: &str,
        content: &Value,
    ) -> CoreResult<ToDevice> {
        let _flow = self.flow.lock().await;
        let (kind, inner) = self.decrypt_olm(sender, sender_device, content).await?;
        match kind.as_str() {
            "room_key" => self
                .accept_room_key(sender, sender_device, &inner, false)
                .map(ToDevice::RoomKey),
            ROOM_KEY_SHARE_TYPE => self
                .accept_room_key(sender, sender_device, &inner, true)
                .map(ToDevice::RoomKey),
            ROOM_KEY_REQUEST_TYPE => Ok(ToDevice::RoomKeyRequest {
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                content: inner,
            }),
            HISTORY_REQUEST_TYPE => Ok(ToDevice::HistoryRequest {
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                content: inner,
            }),
            HISTORY_GRANT_TYPE => Ok(ToDevice::HistoryGrant {
                sender: sender.to_owned(),
                content: inner,
            }),
            HISTORY_SHARE_TYPE => Ok(ToDevice::HistoryShare(inner)),
            CALL_KEY_TYPE => match serde_json::from_value::<CallKeyContent>(inner) {
                Ok(key) => Ok(ToDevice::CallKey {
                    sender: sender.to_owned(),
                    sender_device: sender_device.to_owned(),
                    key,
                }),
                Err(_) => Ok(ToDevice::Other),
            },
            SECRET_TYPE => Ok(ToDevice::Secret {
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                content: inner,
            }),
            P2P_TYPE => Ok(ToDevice::P2p {
                sender: sender.to_owned(),
                sender_device: sender_device.to_owned(),
                content: inner,
            }),
            _ => Ok(ToDevice::Other),
        }
    }

    /// A message of type `kind` over Olm. `device`: `Some` for one device, `None` for all devices
    /// of `user`. Returns the devices it went to.
    pub async fn send_typed(
        &self,
        kind: &str,
        user: &str,
        device: Option<&str>,
        payload: &Value,
    ) -> CoreResult<Vec<String>> {
        let _flow = self.flow.lock().await;
        let devices: Vec<DeviceRow> = self
            .devices_for(&[user.to_owned()])
            .await?
            .into_iter()
            .filter(|d| d.user == user && device.is_none_or(|id| id == d.device_id))
            .collect();
        let sent = self.send_olm(&devices, kind, payload).await?;
        Ok(sent
            .into_iter()
            .filter_map(|s| s.split_once('|').map(|(_, d)| d.to_owned()))
            .collect())
    }

    /// Sends the call key to the devices `targets` (`(address, device)`) over Olm.
    pub async fn send_call_key(
        &self,
        targets: &[(String, String)],
        key: &CallKeyContent,
    ) -> CoreResult<()> {
        let _flow = self.flow.lock().await;
        let mut users: Vec<String> = targets.iter().map(|(u, _)| u.clone()).collect();
        users.dedup();
        let wanted = |d: &DeviceRow| {
            targets
                .iter()
                .any(|(u, id)| *u == d.user && *id == d.device_id)
        };
        let known = self.devices_for(&users).await?;
        if known.iter().filter(|d| wanted(d)).count() < targets.len() {
            // Someone has just signed in on a new device and called from it.
            self.refresh_devices(&users).await?;
        }
        let devices: Vec<DeviceRow> = self
            .devices_for(&users)
            .await?
            .into_iter()
            .filter(wanted)
            .collect();
        let payload = serde_json::to_value(key).map_err(crypto_err)?;
        self.send_olm(&devices, CALL_KEY_TYPE, &payload).await?;
        Ok(())
    }

    /// The outgoing session of a room is no longer good (the members changed).
    pub fn forget_outbound(&self, room_id: &str) -> CoreResult<()> {
        self.store.drop_outbound_session(room_id)
    }
}

/// Parts of encrypted content: (session id, ciphertext, device).
fn megolm_parts(content: &Value) -> CoreResult<(String, String, String)> {
    let get = |k: &str| content.get(k).and_then(Value::as_str).map(str::to_owned);
    if get("algorithm").as_deref() != Some(MEGOLM) {
        return Err(crypto_err("unknown encryption algorithm"));
    }
    match (get("session_id"), get("ciphertext"), get("sender_device")) {
        (Some(a), Some(b), Some(c)) => Ok((a, b, c)),
        _ => Err(crypto_err("an encrypted event without the needed fields")),
    }
}

/// Megolm session id of an encrypted event (if it is one).
#[derive(Debug)]
pub enum ToDevice {
    /// A room's Megolm session key (session id).
    RoomKey(String),
    /// Someone has a message of this device but not its key (spec 05 §5.3.1).
    RoomKeyRequest {
        sender: String,
        sender_device: String,
        content: Value,
    },
    /// The one who invites me to a room allows me to read its history.
    HistoryGrant {
        sender: String,
        content: Value,
    },
    /// Someone came to a room and asks for the keys of its history (spec 05 §5.3.2).
    HistoryRequest {
        sender: String,
        sender_device: String,
        content: Value,
    },
    /// Keys of the history of a room.
    HistoryShare(Value),
    /// A call key from the device `sender`/`sender_device`.
    CallKey {
        sender: String,
        sender_device: String,
        key: CallKeyContent,
    },
    /// A secret chat message (spec 03 §3.10).
    Secret {
        sender: String,
        sender_device: String,
        content: Value,
    },
    /// A direct file transfer signal (spec 03 §3.11).
    P2p {
        sender: String,
        sender_device: String,
        content: Value,
    },
    Other,
}

/// Type of the Olm message of a secret chat.
pub const SECRET_TYPE: &str = "secret";

/// Type of the Olm message of a direct file transfer.
pub const P2P_TYPE: &str = "p2p";

/// Types of the Olm messages about a missing room key: the request and the answer.
pub const ROOM_KEY_REQUEST_TYPE: &str = "room_key_request";
pub const ROOM_KEY_SHARE_TYPE: &str = "room_key_share";

/// Types of the Olm messages about the history of a channel: the request and the answer.
/// The permission to read the history of a room.
pub const HISTORY_GRANT_TYPE: &str = "room_history_grant";
pub const HISTORY_REQUEST_TYPE: &str = "room_history_request";
pub const HISTORY_SHARE_TYPE: &str = "room_history_share";

/// Session id and sending device of encrypted content.
pub fn megolm_sender(content: &Value) -> Option<(String, String)> {
    megolm_parts(content).ok().map(|(s, _, d)| (s, d))
}

pub fn session_of(content: &Value) -> Option<String> {
    megolm_parts(content).ok().map(|(s, _, _)| s)
}
