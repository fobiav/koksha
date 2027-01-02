//! The client of a logged-in account: local database, encryption, event stream, rooms, timeline,
//! contacts and files. One [`Client`] per account.
//!
//! The interface reads ready data (`rooms`, `timeline`, `contacts`) and subscribes to
//! [`ClientUpdate`]: what has changed is read again.

pub mod admin;
mod avatars;
mod calls;
pub mod catalogue;
mod contacts;
mod deletion;
mod extensions;
mod files;
mod history;
pub mod links;
mod manage;
pub mod markup;
mod mentions;
pub mod outage;
mod p2p;
mod password;
mod pins;
pub mod prefs;
mod presence;
mod profiles;
pub mod reports;
mod room_keys;
mod rooms;
mod scheduled;
mod search;
mod secret;
mod spaces;
pub mod stickers;
mod storage;
mod sync;
pub mod telegram;
mod timeline;
pub mod types;

use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, OnceLock};

use koksha_proto::event::ClientMessage;
use sha2::{Digest, Sha256};
use tokio::sync::{broadcast, mpsc, watch};

use crate::account::Session;
use crate::crypto::SecretKey;
use crate::crypto::aead::subkey;
use crate::e2ee::{Identity, Machine};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::ApiClient;
use crate::store::Store;
pub use admin::*;
pub(crate) use avatars::check_avatar;
pub use markup::{MarkupSpan, SpanMention};
pub use outage::Outage;
pub use p2p::LocalFile;
pub use prefs::PersonNote;
pub use types::*;

/// Background work of the core (event stream, sending) runs in its own runtime, however the bridge
/// calls functions.
pub fn runtime() -> &'static tokio::runtime::Runtime {
    static RT: OnceLock<tokio::runtime::Runtime> = OnceLock::new();
    RT.get_or_init(|| {
        tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2)
            .thread_name("koksha-core")
            .enable_all()
            .build()
            .expect("the core runtime is created with fixed settings")
    })
}

#[derive(Clone)]
pub struct Client {
    inner: Arc<Inner>,
}

struct Inner {
    me: String,
    api: ApiClient,
    store: Arc<Store>,
    crypto: Machine,
    updates: broadcast::Sender<ClientUpdate>,
    /// A channel into the open WebSocket (typing…).
    ws_tx: Mutex<Option<mpsc::UnboundedSender<ClientMessage>>>,
    typing: Mutex<HashMap<String, Vec<String>>>,
    /// Ongoing calls by room (from the event stream).
    calls: Mutex<HashMap<String, koksha_proto::call::CallState>>,
    stop: watch::Sender<bool>,
    link: Mutex<LinkState>,
    started: Mutex<bool>,
    /// Chat settings (`prefs.enc`) and their key; written one at a time.
    prefs: Mutex<prefs::ChatPrefs>,
    prefs_key: [u8; 32],
    /// Signs what is published in the person's name.
    identity_key: SecretKey,
    prefs_write: tokio::sync::Mutex<()>,
    /// "Online" state of other people (from the stream and `POST /presence`).
    presence: Mutex<presence::Known>,
    /// The device is idle: repeated to the server after reconnecting.
    idle: Mutex<bool>,
    /// The app is closed or in the background of a phone: the stream only receives.
    away: std::sync::atomic::AtomicBool,
    /// Check the connection now, see `check_connection`.
    nudge: tokio::sync::Notify,
    /// Messages of others from the stream while it catches up after a break; `None`: it goes live.
    missed: Mutex<Option<Vec<koksha_proto::room::RoomEvent>>>,
    /// Messages for extensions.
    fresh: extensions::FreshMessages,
    /// Own visibility settings.
    privacy: Mutex<PrivacySettings>,
    /// When the disappearing messages I opened will disappear (`event_id` → ms).
    expiry: Mutex<HashMap<String, i64>>,
    /// How fresh the saved members of rooms are.
    members: Mutex<HashMap<String, rooms::MembersAge>>,
    /// Sessions whose key has already been asked for in this run.
    keys_asked: Mutex<HashSet<String>>,
    /// Keys of what was written in channels before I came.
    history: Mutex<history::HistoryKeys>,
    /// Queued messages the server has accepted but the stream has not brought yet (`event_id` →
    /// `txn_id`). The lock also covers replacing a queued message with its event, so the timeline
    /// never shows both or neither.
    delivered: Mutex<HashMap<String, String>>,
    /// Whose turn it is to send the queue of a room.
    sending: Mutex<HashMap<String, Arc<tokio::sync::Mutex<()>>>>,
    deletions: Mutex<deletion::Deletions>,
    /// Secret chats, in memory only.
    secrets: Mutex<secret::SecretChats>,
    secret_pinger: Mutex<bool>,
    /// Direct file transfer: what is being downloaded and given to whom.
    p2p: Mutex<p2p::Transfers>,
    /// Profiles of known people have already been compared in this run.
    profiles_checked: Mutex<bool>,
    /// Name of deleted accounts in the language of the interface.
    deleted_name: Mutex<String>,
}

/// Folder of the account database: its name does not reveal the address.
fn account_dir(data_dir: &Path, address: &str) -> PathBuf {
    let h = Sha256::digest(address.as_bytes());
    let name: String = h.iter().take(8).map(|b| format!("{b:02x}")).collect();
    data_dir.join("accounts").join(name)
}

fn open_store(session: &Session, data_dir: &Path) -> CoreResult<Store> {
    let device_key = SecretKey::from_b64(&session.device_key)?;
    let local = subkey(&device_key.seed(), "koksha local db");
    let path = account_dir(data_dir, &session.address).join(format!("{}.db", session.device_id));
    Store::open(&path, local)
}

/// After a move: conversations of the old address stay readable in the new account.
pub fn keep_history(old: &Session, new: &Session, data_dir: &Path) -> CoreResult<()> {
    open_store(new, data_dir)?.import_archive(
        &open_store(old, data_dir)?,
        &old.address,
        &new.address,
    )?;
    Ok(())
}

/// Deletes local account data (after logging out).
pub fn delete_local_data(data_dir: &Path, address: &str) -> CoreResult<()> {
    let dir = account_dir(data_dir, address);
    match std::fs::remove_dir_all(&dir) {
        Ok(()) => Ok(()),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(()),
        Err(e) => Err(CoreError::new(CoreErrorKind::Io, e.to_string())),
    }
}

impl Client {
    /// Opens the account database (`data_dir` is the app data folder).
    pub fn open(session: &Session, data_dir: &Path) -> CoreResult<Self> {
        Self::with_store(session, open_store(session, data_dir)?)
    }

    /// A client with an in-memory database, for tests.
    pub fn in_memory(session: &Session) -> CoreResult<Self> {
        let device_key = SecretKey::from_b64(&session.device_key)?;
        Self::with_store(
            session,
            Store::in_memory(subkey(&device_key.seed(), "koksha local db"))?,
        )
    }

    fn with_store(session: &Session, store: Store) -> CoreResult<Self> {
        let store = Arc::new(store);
        let api = ApiClient::new(&session.api_url, &session.token)?;
        let backup_key = koksha_proto::encoding::b64_decode_exact::<32>(&session.backup_key)
            .map_err(|_| CoreError::new(CoreErrorKind::Crypto, "the backup key is damaged"))?;
        let crypto = Machine::load(
            store.clone(),
            api.clone(),
            Identity {
                user: session.address.clone(),
                device_id: session.device_id.clone(),
                device_key: SecretKey::from_b64(&session.device_key)?,
                backup_key,
            },
        )?;
        let identity_key = SecretKey::from_b64(&session.identity_key)?;
        let prefs_key = crate::crypto::prefs_key(&identity_key.seed());
        let (updates, _) = broadcast::channel(256);
        let (stop, _) = watch::channel(false);
        let client = Self {
            inner: Arc::new(Inner {
                me: session.address.clone(),
                api,
                store,
                crypto,
                updates,
                ws_tx: Mutex::new(None),
                typing: Mutex::new(HashMap::new()),
                calls: Mutex::new(HashMap::new()),
                stop,
                link: Mutex::new(LinkState::Connecting),
                started: Mutex::new(false),
                prefs: Mutex::new(prefs::ChatPrefs::default()),
                prefs_key,
                identity_key,
                prefs_write: tokio::sync::Mutex::new(()),
                presence: Mutex::default(),
                profiles_checked: Mutex::new(false),
                deleted_name: Mutex::new("Deleted account".into()),
                idle: Mutex::new(false),
                away: std::sync::atomic::AtomicBool::new(false),
                nudge: tokio::sync::Notify::new(),
                missed: Mutex::default(),
                fresh: extensions::FreshMessages::default(),
                members: Mutex::default(),
                keys_asked: Mutex::default(),
                history: Mutex::default(),
                privacy: Mutex::new(PrivacySettings::default()),
                expiry: Mutex::new(HashMap::new()),
                delivered: Mutex::new(HashMap::new()),
                sending: Mutex::default(),
                deletions: Mutex::default(),
                secrets: Mutex::new(HashMap::new()),
                secret_pinger: Mutex::new(false),
                p2p: Mutex::default(),
            }),
        };
        client.load_local_prefs();
        client.sort_out_old_reports()?;
        Ok(client)
    }

    pub fn me(&self) -> &str {
        &self.inner.me
    }

    pub fn subscribe(&self) -> broadcast::Receiver<ClientUpdate> {
        self.inner.updates.subscribe()
    }

    fn emit(&self, u: ClientUpdate) {
        // No subscribers is not an error.
        let _ = self.inner.updates.send(u);
    }

    /// Starts the event stream (once).
    pub fn start(&self) {
        let mut started = self.inner.started.lock().unwrap_or_else(|e| e.into_inner());
        if *started {
            return;
        }
        *started = true;
        let me = self.clone();
        runtime().spawn(async move { me.run().await });
    }

    /// Stops the event stream. Secret chats are closed for both sides.
    pub fn stop(&self) {
        // `send_replace`: the value changes even if nobody is listening now.
        self.inner.stop.send_replace(true);
        self.p2p_stop();
        if !self.secret_chats().is_empty() {
            let me = self.clone();
            runtime().spawn(async move { me.secret_close_all().await });
        }
    }
}
