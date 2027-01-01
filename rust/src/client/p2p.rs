//! Direct file transfer (spec 03 §3.11): who shares and downloads what. The connection and pieces
//! are in `crate::p2p`, here are signals over `to_device`, own files and download progress.

use std::collections::{HashMap, HashSet, VecDeque};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;

use koksha_proto::ServerInfo;
use serde_json::{Value, json};
use tokio::sync::{Notify, OnceCell, mpsc, oneshot, watch};
use tokio::task::JoinSet;
use tokio::time::{Instant, sleep_until, timeout};

use super::timeline::{is_disappearing, text_content};
use super::{Client, ClientUpdate, P2pFile, P2pState, P2pTransfer, UpdateKind};
use crate::crypto::random_id;
use crate::e2ee::P2P_TYPE;
use crate::error::{CoreError, CoreErrorKind, CoreResult, ErrorCode};
use crate::net::Http;
use crate::p2p::failed;
use crate::p2p::pieces::{self, Meta, PIECE, Part};
use crate::p2p::rtc::{self, Channel, Msg, Stage};
use crate::p2p::wire::{Device, Frame, FrameKind, Request, Signal, frames};

/// In rooms with up to this many members everyone is asked for the file.
const ASK_ALL_MEMBERS: usize = 16;
/// Sharers in one list.
const PEERS_MAX: usize = 32;
/// Whom a download takes from at once.
const SHARERS_MAX: usize = 8;
/// Connections to one device. After a lost packet a connection halves its speed and grows again
/// slowly, so on a long route one connection never fills it: 12 MB/s, 50 ms and one packet of a
/// thousand lost give 1.4 MB/s with one connection and 10.8 with eight.
const LINES_MAX: usize = 8;
/// Devices this one gives files to at once.
const UPLOADS_MAX: usize = 16;
/// Unanswered piece requests per connection.
const REQUESTS_MAX: usize = 4;
/// How long to wait for an answer to a connection offer.
const ANSWER_TIMEOUT: Duration = Duration::from_secs(30);
/// A connection silent for longer counts as lost.
const STALL: Duration = Duration::from_secs(30);
/// How often to ask again while there is nobody to download from.
const ASK_EVERY: Duration = Duration::from_secs(20);
const PROGRESS_EVERY: Duration = Duration::from_millis(300);
/// The speed is an average over this time.
const SPEED_OVER: Duration = Duration::from_secs(3);

/// An own copy of a file: shared while `seeding`.
#[derive(Debug, Clone)]
pub struct LocalFile {
    pub meta: Meta,
    pub room_id: String,
    /// Sender of the message with the file.
    pub sender: String,
    pub path: PathBuf,
    pub seeding: bool,
}

#[derive(Default)]
pub(super) struct Transfers {
    downloads: HashMap<String, Download>,
    /// Who else shares files owned by this device.
    seeders: HashMap<String, Vec<Device>>,
    /// Offers waiting for an answer: `(who, device, session)`.
    answers: HashMap<(String, String, String), oneshot::Sender<String>>,
    /// Whom we are giving to now.
    uploads: HashMap<Taker, Giving>,
    /// How the last connection of a file went.
    notes: HashMap<String, String>,
}

/// `(file, device)`.
type Taker = (String, Device);

/// Giving a file to a device.
struct Giving {
    /// Sessions of its connections.
    lines: HashSet<String>,
    speed: Speed,
    total: Total,
}

/// How much has gone through since the first connection opened.
#[derive(Default)]
struct Total {
    since: Option<Instant>,
    bytes: u64,
    /// The most connections at once.
    lines: usize,
}

impl Total {
    fn opened(&mut self, lines: usize) {
        self.since.get_or_insert_with(Instant::now);
        self.lines = self.lines.max(lines);
    }

    /// A line for the journal; `None`: nothing has gone.
    fn note(&self, what: &str) -> Option<String> {
        let seconds = self.since?.elapsed().as_secs_f64().max(0.1);
        #[allow(clippy::cast_precision_loss)]
        let mb = self.bytes as f64 / 1e6;
        (self.bytes > 0).then(|| {
            format!(
                "{what}: {mb:.1} MB in {seconds:.1} s, {:.1} MB/s, {} connections",
                mb / seconds,
                self.lines
            )
        })
    }
}

/// Bytes exchanged a moment ago.
#[derive(Default)]
struct Speed(VecDeque<(Instant, u64)>);

impl Speed {
    fn add(&mut self, bytes: usize) {
        let now = Instant::now();
        self.0.push_back((now, bytes as u64));
        while self.0.front().is_some_and(|(at, _)| now - *at > SPEED_OVER) {
            self.0.pop_front();
        }
    }

    fn per_second(&self) -> u64 {
        let now = Instant::now();
        let recent = || self.0.iter().filter(|(at, _)| now - *at <= SPEED_OVER);
        let Some((since, _)) = recent().next() else {
            return 0;
        };
        // The first moments would give a wild number.
        let ms = (now - *since).as_millis().max(500);
        let bytes: u64 = recent().map(|(_, b)| b).sum();
        u64::try_from(u128::from(bytes) * 1000 / ms).unwrap_or(u64::MAX)
    }
}

struct Download {
    signals: mpsc::Sender<(Device, Signal)>,
    cancel: watch::Sender<bool>,
    done: u64,
    peers: u32,
    speed: u64,
    link: Link,
    /// The download stopped with an error.
    error: bool,
}

/// While nothing is being downloaded.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
enum Link {
    #[default]
    Searching,
    Connecting,
    Unreachable,
}

/// Shared work of all connections of one download.
struct Job {
    meta: Meta,
    dir: PathBuf,
    ready: OnceCell<Vec<u8>>,
    state: Mutex<JobState>,
    /// A piece returned to the queue or the last one was downloaded.
    changed: Notify,
}

#[derive(Default)]
struct JobState {
    todo: VecDeque<u32>,
    left: u32,
    part: Option<Part>,
    /// Open connections to each sharer.
    open: HashMap<Device, usize>,
    /// Sharers whose first connection has opened: more are asked for.
    widen: Vec<Device>,
    /// The last one did not open.
    unreachable: bool,
    speed: Speed,
    total: Total,
}

/// An open connection of a download.
struct Opened<'a> {
    job: &'a Job,
    from: &'a Device,
}

impl<'a> Opened<'a> {
    fn new(job: &'a Job, from: &'a Device) -> Self {
        let mut s = job.state();
        let lines = s.open.entry(from.clone()).or_default();
        *lines += 1;
        if *lines == 1 {
            s.widen.push(from.clone());
        }
        s.unreachable = false;
        let lines = s.open.values().sum();
        s.total.opened(lines);
        drop(s);
        Self { job, from }
    }
}

impl Drop for Opened<'_> {
    fn drop(&mut self) {
        let mut s = self.job.state();
        if let Some(lines) = s.open.get_mut(self.from) {
            *lines -= 1;
            if *lines == 0 {
                s.open.remove(self.from);
            }
        }
    }
}

impl Job {
    fn state(&self) -> MutexGuard<'_, JobState> {
        self.state.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn give_back(&self, pieces: impl IntoIterator<Item = u32>) {
        self.state().todo.extend(pieces);
        self.changed.notify_waiters();
    }

    fn is_done(&self) -> bool {
        self.ready.initialized() && self.state().left == 0
    }
}

/// Pieces taken by a connection: returned to the others if it breaks.
struct Taken<'a> {
    job: &'a Job,
    pieces: HashMap<u32, Vec<u8>>,
}

impl Drop for Taken<'_> {
    fn drop(&mut self) {
        self.job.give_back(self.pieces.drain().map(|(i, _)| i));
    }
}

/// A connection of an upload has ended: its place is freed even if the task breaks.
struct Upload {
    client: Client,
    taker: Taker,
    sess: String,
}

impl Upload {
    /// `None`: there are enough connections to this device or devices.
    fn start(client: &Client, taker: Taker, sess: String) -> Option<Self> {
        let mut t = client.transfers();
        if !t.uploads.contains_key(&taker) && t.uploads.len() >= UPLOADS_MAX {
            return None;
        }
        let giving = t.uploads.entry(taker.clone()).or_insert_with(|| Giving {
            lines: HashSet::new(),
            speed: Speed::default(),
            total: Total::default(),
        });
        let free = giving.lines.len() < LINES_MAX && giving.lines.insert(sess.clone());
        drop(t);
        free.then(|| Self {
            client: client.clone(),
            taker,
            sess,
        })
    }

    fn update(&self, f: impl FnOnce(&mut Giving)) {
        if let Some(g) = self.client.transfers().uploads.get_mut(&self.taker) {
            f(g);
        }
    }
}

impl Drop for Upload {
    fn drop(&mut self) {
        let mut t = self.client.transfers();
        if let Some(g) = t.uploads.get_mut(&self.taker) {
            g.lines.remove(&self.sess);
            if g.lines.is_empty() {
                let note = g.total.note("gave");
                t.uploads.remove(&self.taker);
                if let Some(note) = note {
                    t.notes.insert(self.taker.0.clone(), note);
                }
            }
        }
        drop(t);
        self.client.emit_p2p(&self.taker.0);
    }
}

pub(super) fn parse_p2p(content: &Value) -> Option<Meta> {
    serde_json::from_value::<Meta>(content.get("p2p")?.clone())
        .ok()
        .filter(Meta::is_valid)
}

pub(super) fn p2p_file(content: &Value) -> Option<P2pFile> {
    parse_p2p(content).map(|m| P2pFile {
        name: pieces::safe_name(&m.name),
        id: m.id,
        mime: m.mime,
        size: m.size,
    })
}

async fn blocking<T: Send + 'static>(
    f: impl FnOnce() -> CoreResult<T> + Send + 'static,
) -> CoreResult<T> {
    tokio::task::spawn_blocking(f).await.map_err(failed)?
}

impl Client {
    fn transfers(&self) -> MutexGuard<'_, Transfers> {
        self.inner.p2p.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Remembers how a connection went; the app writes it to the journal.
    fn note_p2p(&self, file: &str, note: String) {
        self.transfers().notes.insert(file.to_owned(), note);
        self.emit_p2p(file);
    }

    fn emit_p2p(&self, file: &str) {
        self.emit(ClientUpdate {
            room_id: Some(file.to_owned()),
            ..ClientUpdate::of(UpdateKind::P2p)
        });
    }

    async fn server_info(&self) -> CoreResult<ServerInfo> {
        let url = self
            .inner
            .api
            .base()
            .join("/api/info")
            .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
        Http::shared().get_json(url, None).await
    }

    /// The largest file for an ordinary upload, bytes; 0 if the server does not report it.
    pub async fn file_max(&self) -> CoreResult<u64> {
        Ok(self.server_info().await?.file_max)
    }

    /// Without STUN only connections inside the own network remain.
    pub async fn stun(&self) -> Vec<String> {
        self.server_info().await.map(|i| i.stun).unwrap_or_default()
    }

    /// Send a file directly: the file stays in place and is shared from here while the app runs.
    /// Returns the `txn_id` of the message.
    pub async fn send_p2p_file(
        &self,
        room_id: &str,
        path: &Path,
        caption: &str,
    ) -> CoreResult<String> {
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_else(|| "file".into());
        let p = path.to_owned();
        let (hashes, root, size) = blocking(move || pieces::hash_file(&p)).await?;
        let mut id = [0u8; 16];
        getrandom::fill(&mut id).map_err(failed)?;
        let meta = Meta {
            id: id.iter().map(|b| format!("{b:02x}")).collect(),
            mime: super::files::guess_mime(&name).to_owned(),
            name,
            size,
            piece: PIECE,
            root,
            owner: self.inner.crypto.device_id().to_owned(),
        };
        let mut content = text_content(caption);
        content["p2p"] = json!(meta);
        self.inner.store.save_p2p(
            &LocalFile {
                meta,
                room_id: room_id.to_owned(),
                sender: self.inner.me.clone(),
                path: path.to_owned(),
                seeding: true,
            },
            &hashes,
        )?;
        self.queue_message(room_id, content)
    }

    /// The state of the file on this device.
    pub fn p2p_transfer(&self, file: &str) -> P2pTransfer {
        let local = self
            .inner
            .store
            .p2p_file(file)
            .ok()
            .flatten()
            .filter(|f| pieces::is_intact(&f.path, &f.meta));
        let t = self.transfers();
        let uploads: Vec<_> = t
            .uploads
            .iter()
            .filter(|((f, _), g)| f == file && g.total.since.is_some())
            .map(|(_, g)| g.speed.per_second())
            .collect();
        let mut out = P2pTransfer {
            state: P2pState::Absent,
            done: 0,
            peers: u32::try_from(uploads.len()).unwrap_or(u32::MAX),
            speed: uploads.iter().sum(),
            note: t.notes.get(file).cloned().unwrap_or_default(),
            path: None,
        };
        if let Some(f) = local {
            out.state = if f.seeding {
                P2pState::Seeding
            } else {
                P2pState::Ready
            };
            out.done = f.meta.size;
            out.path = Some(f.path.to_string_lossy().into_owned());
        } else if let Some(d) = t.downloads.get(file) {
            out.state = match (d.error, d.peers) {
                (true, _) => P2pState::Failed,
                (_, 0) => match d.link {
                    Link::Searching => P2pState::Searching,
                    Link::Connecting => P2pState::Connecting,
                    Link::Unreachable => P2pState::Unreachable,
                },
                _ => P2pState::Downloading,
            };
            out.done = d.done;
            out.peers = d.peers;
            out.speed = d.speed;
        }
        out
    }

    /// Download a file from a message to the folder `dir`. An unfinished download continues from
    /// the same place.
    pub fn p2p_download(&self, room_id: &str, event_id: &str, dir: &Path) -> CoreResult<()> {
        let (sender, _, body) = self
            .inner
            .store
            .event_for_forward(event_id)?
            .ok_or_else(|| CoreError::api(ErrorCode::NotFound, "no such message"))?;
        let meta = body
            .get("content")
            .and_then(parse_p2p)
            .ok_or_else(|| failed("the message has no file"))?;
        let file = meta.id.clone();
        let (signals, rx) = mpsc::channel(64);
        let (cancel, cancelled) = watch::channel(false);
        {
            let mut t = self.transfers();
            if t.downloads.get(&file).is_some_and(|d| !d.error) {
                return Ok(());
            }
            t.downloads.insert(
                file.clone(),
                Download {
                    signals,
                    cancel,
                    done: 0,
                    peers: 0,
                    speed: 0,
                    link: Link::Searching,
                    error: false,
                },
            );
        }
        self.emit_p2p(&file);
        let job = Arc::new(Job {
            meta,
            dir: dir.to_owned(),
            ready: OnceCell::new(),
            state: Mutex::default(),
            changed: Notify::new(),
        });
        let (me, room) = (self.clone(), room_id.to_owned());
        super::runtime().spawn(async move {
            let r = me.download(&job, &room, &sender, rx, cancelled).await;
            {
                let mut t = me.transfers();
                match r {
                    Ok(_) => {
                        t.downloads.remove(&file);
                    }
                    Err(_) => {
                        if let Some(d) = t.downloads.get_mut(&file) {
                            d.error = true;
                            d.peers = 0;
                        }
                    }
                }
            }
            me.emit_p2p(&file);
            // The owner will tell the others about the new copy.
            if matches!(r, Ok(true)) {
                me.tell_owner(&job.meta, &sender, |file| Signal::Have { file })
                    .await;
            }
        });
        Ok(())
    }

    /// Stop the download and erase what was downloaded.
    pub fn p2p_cancel(&self, file: &str) {
        let mut t = self.transfers();
        // After an error the task is gone: only its record is removed.
        if t.downloads.get(file).is_some_and(|d| d.error) {
            t.downloads.remove(file);
        } else if let Some(d) = t.downloads.get(file) {
            let _ = d.cancel.send(true);
        }
        drop(t);
        self.emit_p2p(file);
    }

    /// Whether to share the own copy. The file itself is not touched.
    pub async fn p2p_set_seeding(&self, file: &str, on: bool) -> CoreResult<()> {
        self.inner.store.set_p2p_seeding(file, on)?;
        self.emit_p2p(file);
        if let Some(f) = self.inner.store.p2p_file(file)? {
            self.tell_owner(&f.meta, &f.sender, |file| {
                if on {
                    Signal::Have { file }
                } else {
                    Signal::Gone { file }
                }
            })
            .await;
        }
        Ok(())
    }

    /// The message with the file was deleted: no longer share or download.
    pub(super) fn p2p_forget(&self, body: &Value) {
        let Some(meta) = body.get("content").and_then(parse_p2p) else {
            return;
        };
        self.inner.store.set_p2p_seeding(&meta.id, false).ok();
        self.p2p_cancel(&meta.id);
    }

    /// Logout or stop: downloads end, unfinished files stay.
    pub(super) fn p2p_stop(&self) {
        // Tasks see the closed cancel channel and finish.
        self.transfers().downloads.clear();
    }

    async fn signal(&self, to: &Device, signal: &Signal) -> CoreResult<()> {
        let payload = serde_json::to_value(signal).map_err(failed)?;
        self.inner
            .crypto
            .send_typed(P2P_TYPE, &to.0, Some(&to.1), &payload)
            .await
            .map(|_| ())
    }

    async fn tell_owner(&self, meta: &Meta, sender: &str, signal: impl Fn(String) -> Signal) {
        if meta.owner != self.inner.crypto.device_id() {
            // The owner is offline and will learn when asked for the file again.
            let owner = (sender.to_owned(), meta.owner.clone());
            self.signal(&owner, &signal(meta.id.clone())).await.ok();
        }
    }

    // --- signals -----------------------------------------------------------

    /// A signal from the device `from`. Unknown ones are skipped.
    pub(super) fn accept_p2p(&self, from: Device, content: Value) {
        let Ok(signal) = serde_json::from_value::<Signal>(content) else {
            return;
        };
        match signal {
            Signal::Want { file, sess } => {
                let me = self.clone();
                super::runtime().spawn(async move { me.serve_want(from, file, sess).await.ok() });
            }
            Signal::Answer { sess, sdp, .. } => {
                let key = (from.0, from.1, sess);
                if let Some(tx) = self.transfers().answers.remove(&key) {
                    let _ = tx.send(sdp);
                }
            }
            Signal::Bye { sess, .. } => {
                self.transfers().answers.remove(&(from.0, from.1, sess));
            }
            Signal::Offer { ref file, .. } | Signal::Peers { ref file, .. } => {
                if let Some(d) = self.transfers().downloads.get(file) {
                    let _ = d.signals.try_send((from, signal));
                }
            }
            Signal::Have { file } => {
                let me = self.clone();
                super::runtime().spawn(async move {
                    if me.shared_with(&file, &from.0).await.is_some() {
                        let mut t = me.transfers();
                        let list = t.seeders.entry(file).or_default();
                        if !list.contains(&from) {
                            if list.len() >= PEERS_MAX {
                                list.remove(0);
                            }
                            list.push(from);
                        }
                    }
                });
            }
            Signal::Gone { file } => {
                if let Some(list) = self.transfers().seeders.get_mut(&file) {
                    list.retain(|d| *d != from);
                }
            }
        }
    }

    /// An own file if `user` is in its room now.
    async fn shared_with(&self, file: &str, user: &str) -> Option<LocalFile> {
        let f = self.inner.store.p2p_file(file).ok()??;
        let members = self.active_members(&f.room_id).await.ok()?;
        members.iter().any(|m| m == user).then_some(f)
    }

    // --- sharing -----------------------------------------------------------

    async fn serve_want(&self, to: Device, file: String, sess: String) -> CoreResult<()> {
        let Some(f) = self.shared_with(&file, &to.0).await else {
            return Ok(());
        };
        let peers: Vec<Device> = self
            .transfers()
            .seeders
            .get(&file)
            .map(|l| l.iter().filter(|d| **d != to).cloned().collect())
            .unwrap_or_default();
        if !f.seeding || !pieces::is_intact(&f.path, &f.meta) {
            if !peers.is_empty() {
                self.signal(&to, &Signal::Peers { file, peers }).await?;
            }
            return Ok(());
        }
        let taker = (file.clone(), to.clone());
        let Some(upload) = Upload::start(self, taker, sess.clone()) else {
            return Ok(());
        };
        let offer = rtc::Offer::new(&self.stun().await, true).await?;
        let (tx, answer) = oneshot::channel();
        let wait = (to.0.clone(), to.1.clone(), sess.clone());
        self.transfers().answers.insert(wait.clone(), tx);
        let sent = self
            .signal(
                &to,
                &Signal::Offer {
                    file,
                    sess,
                    sdp: offer.sdp.clone(),
                    peers,
                },
            )
            .await;
        let answer = match sent {
            Ok(()) => timeout(ANSWER_TIMEOUT, answer).await,
            Err(e) => {
                self.transfers().answers.remove(&wait);
                return Err(e);
            }
        };
        self.transfers().answers.remove(&wait);
        let Ok(Ok(sdp)) = answer else {
            return Ok(());
        };
        let mine = rtc::addresses(&offer.sdp);
        let mut ch = offer.accept(&sdp)?;
        let stage = ch.opened().await;
        let mut tell = false;
        upload.update(|g| {
            tell = g.total.since.is_none();
            if stage == Stage::Open {
                g.total.opened(g.lines.len());
            }
        });
        if tell {
            self.note_p2p(&f.meta.id, how("giving", stage, &mine, &sdp));
        }
        if stage != Stage::Open {
            return Ok(());
        }
        self.serve(ch, &f, &upload).await
    }

    /// Answers requests while the connection is alive and sharing has not stopped.
    async fn serve(&self, mut ch: Channel, f: &LocalFile, upload: &Upload) -> CoreResult<()> {
        let mut stop = self.inner.stop.subscribe();
        let mut told = Instant::now();
        loop {
            let msg = tokio::select! {
                m = ch.recv() => m,
                () = async { stop.wait_for(|s| *s).await.ok(); } => None,
            };
            let Some(Msg::Text(text)) = msg else {
                return Ok(());
            };
            let id = &f.meta.id;
            if !self.inner.store.p2p_file(id)?.is_some_and(|f| f.seeding) {
                return Ok(());
            }
            let (kind, index, data) = match serde_json::from_str(&text) {
                Ok(Request::Hashes) => (FrameKind::Hashes, 0, self.inner.store.p2p_hashes(id)?),
                Ok(Request::Get { i }) if i < f.meta.pieces() => {
                    let (path, meta) = (f.path.clone(), f.meta.clone());
                    let piece = blocking(move || pieces::read_piece(&path, &meta, i)).await;
                    (FrameKind::Piece, i, piece.ok())
                }
                Ok(Request::Get { i }) => (FrameKind::Piece, i, None),
                Ok(Request::No { .. }) | Err(_) => return Ok(()),
            };
            let Some(data) = data else {
                let no = serde_json::to_string(&Request::No { i: index }).map_err(failed)?;
                ch.send(Msg::Text(no)).await;
                continue;
            };
            for frame in frames(kind, index, &data) {
                if !ch.send(Msg::Binary(frame)).await {
                    return Ok(());
                }
            }
            upload.update(|g| {
                g.speed.add(data.len());
                g.total.bytes += data.len() as u64;
            });
            if told.elapsed() >= PROGRESS_EVERY {
                told = Instant::now();
                self.emit_p2p(id);
            }
        }
    }

    // --- downloading -------------------------------------------------------

    /// `true`: the file is downloaded, `false`: stopped.
    async fn download(
        &self,
        job: &Arc<Job>,
        room_id: &str,
        sender: &str,
        mut signals: mpsc::Receiver<(Device, Signal)>,
        mut cancelled: watch::Receiver<bool>,
    ) -> CoreResult<bool> {
        let meta = &job.meta;
        let members = self.active_members(room_id).await?;
        let stun = self.stun().await;
        let owner: Device = (sender.to_owned(), meta.owner.clone());
        let me: Device = (
            self.inner.me.clone(),
            self.inner.crypto.device_id().to_owned(),
        );
        let mut known = HashSet::from([owner]);
        let mut connected: HashSet<(Device, String)> = HashSet::new();
        let mut conns: JoinSet<((Device, String), CoreResult<()>)> = JoinSet::new();
        // First connections have one session for the whole download, each of the further ones its
        // own: an offer without it is not accepted.
        let sess = random_id();
        let mut further: HashMap<String, Device> = HashMap::new();
        let mut ask_at = Instant::now();
        let mut report_at = Instant::now();
        loop {
            if job.is_done() {
                break;
            }
            let changed = job.changed.notified();
            tokio::select! {
                asked = async { cancelled.wait_for(|c| *c).await.is_ok() } => {
                    // The channel is closed: the app is stopping, what was started will be useful
                    // later.
                    if asked {
                        drop(conns);
                        job.state().part = None;
                        std::fs::remove_file(pieces::part_path(&job.dir, meta)).ok();
                    }
                    return Ok(false);
                }
                () = changed => {}
                () = sleep_until(ask_at) => {
                    ask_at = Instant::now() + ASK_EVERY;
                    if connected.is_empty() {
                        self.ask(meta, &sess, &known, &members).await;
                    }
                }
                () = sleep_until(report_at) => {
                    report_at = Instant::now() + PROGRESS_EVERY;
                    self.report(job, !connected.is_empty());
                    for d in self.widened(job) {
                        further.retain(|_, of| *of != d);
                        let more: Vec<String> = (1..LINES_MAX).map(|_| random_id()).collect();
                        further.extend(more.iter().map(|s| (s.clone(), d.clone())));
                        let (me, file) = (self.clone(), meta.id.clone());
                        super::runtime().spawn(async move {
                            for sess in more {
                                let want = Signal::Want { file: file.clone(), sess };
                                me.signal(&d, &want).await.ok();
                            }
                        });
                    }
                }
                Some((from, signal)) = signals.recv() => {
                    if !members.contains(&from.0) {
                        continue;
                    }
                    let peers = match signal {
                        Signal::Offer { sess: s, sdp, peers, .. }
                            if s == sess || further.get(&s) == Some(&from) =>
                        {
                            known.insert(from.clone());
                            let first = s == sess;
                            let sharers = connected.iter().filter(|(_, s)| *s == sess).count();
                            let line = (from, s);
                            if (!first || sharers < SHARERS_MAX) && connected.insert(line.clone()) {
                                let (c, job, stun) = (self.clone(), job.clone(), stun.clone());
                                conns.spawn(async move {
                                    let r = c.fetch_from(&job, &line, first, &sdp, &stun).await;
                                    (line, r)
                                });
                            }
                            peers
                        }
                        Signal::Peers { peers, .. } => peers,
                        _ => continue,
                    };
                    for p in peers.into_iter().take(PEERS_MAX) {
                        if p != me && members.contains(&p.0) && known.insert(p.clone()) {
                            let want = Signal::Want { file: meta.id.clone(), sess: sess.clone() };
                            self.signal(&p, &want).await.ok();
                        }
                    }
                }
                Some(r) = conns.join_next() => {
                    let (line, r) = r.map_err(failed)?;
                    connected.remove(&line);
                    // The disk cannot be written: other sharers will not help.
                    if let Err(e) = r && e.kind == CoreErrorKind::Io {
                        return Err(e);
                    }
                    if connected.is_empty() {
                        ask_at = ask_at.min(Instant::now() + Duration::from_secs(3));
                    }
                }
            }
        }
        drop(conns);
        if let Some(note) = job.state().total.note("downloaded") {
            self.transfers().notes.insert(meta.id.clone(), note);
        }
        let part = job.state().part.take().ok_or_else(|| failed("no file"))?;
        let j = job.clone();
        let path = blocking(move || part.finish(&j.dir, &j.meta)).await?;
        let hashes = job.ready.get().ok_or_else(|| failed("no hashes"))?;
        self.inner.store.save_p2p(
            &LocalFile {
                meta: meta.clone(),
                room_id: room_id.to_owned(),
                sender: sender.to_owned(),
                path,
                seeding: true,
            },
            hashes,
        )?;
        Ok(true)
    }

    /// Sharers to ask for more connections: one is enough for the rest of a small file.
    fn widened(&self, job: &Job) -> Vec<Device> {
        let mut s = job.state();
        if !job.ready.initialized() {
            return Vec::new();
        }
        let few = s.left as usize <= REQUESTS_MAX;
        let all = std::mem::take(&mut s.widen);
        if few { Vec::new() } else { all }
    }

    fn report(&self, job: &Job, connecting: bool) {
        let left = job.ready.initialized().then(|| job.state().left);
        let done = left.map_or(0, |left| {
            job.meta
                .size
                .saturating_sub(u64::from(left) * job.meta.piece)
        });
        let (peers, speed, unreachable) = {
            let s = job.state();
            let sharers = u32::try_from(s.open.len()).unwrap_or(u32::MAX);
            (sharers, s.speed.per_second(), s.unreachable)
        };
        let link = match (unreachable, connecting) {
            (true, _) => Link::Unreachable,
            (_, true) => Link::Connecting,
            _ => Link::Searching,
        };
        let now = (done, peers, speed, link);
        let changed = match self.transfers().downloads.get_mut(&job.meta.id) {
            Some(d) if (d.done, d.peers, d.speed, d.link) != now => {
                (d.done, d.peers, d.speed, d.link) = now;
                true
            }
            _ => false,
        };
        if changed {
            self.emit_p2p(&job.meta.id);
        }
    }

    /// Asks everyone who may have the file.
    async fn ask(&self, meta: &Meta, sess: &str, known: &HashSet<Device>, members: &[String]) {
        let want = Signal::Want {
            file: meta.id.clone(),
            sess: sess.to_owned(),
        };
        let everyone = members.len() <= ASK_ALL_MEMBERS;
        if everyone && let Ok(payload) = serde_json::to_value(&want) {
            for user in members {
                // Someone is unavailable: ask the rest.
                self.inner
                    .crypto
                    .send_typed(P2P_TYPE, user, None, &payload)
                    .await
                    .ok();
            }
        }
        for d in known {
            if !(everyone && members.contains(&d.0)) {
                self.signal(d, &want).await.ok();
            }
        }
    }

    async fn fetch_from(
        &self,
        job: &Job,
        (from, sess): &(Device, String),
        first: bool,
        sdp: &str,
        stun: &[String],
    ) -> CoreResult<()> {
        let theirs = sdp;
        let (sdp, mut ch) = rtc::answer(sdp, stun).await?;
        let mine = rtc::addresses(&sdp);
        self.signal(
            from,
            &Signal::Answer {
                file: job.meta.id.clone(),
                sess: sess.clone(),
                sdp,
            },
        )
        .await?;
        let stage = ch.opened().await;
        if first {
            self.note_p2p(&job.meta.id, how("downloading", stage, &mine, theirs));
        }
        if stage != Stage::Open {
            let mut s = job.state();
            s.unreachable = s.open.is_empty();
            drop(s);
            return Err(failed("the devices cannot connect"));
        }
        let _open = Opened::new(job, from);
        fetch(job, ch).await
    }
}

/// A line for the journal. Without external addresses on both sides devices connect only inside one
/// network.
fn how(what: &str, stage: Stage, mine: &str, theirs: &str) -> String {
    let result = match stage {
        Stage::Open => "connected",
        Stage::Reached => "packets go through, but the channel did not open",
        Stage::Silent => "no packet got through",
    };
    let theirs = rtc::addresses(theirs);
    format!("{what}: {result}; own addresses: {mine}; of the other side: {theirs}")
}

async fn request(ch: &Channel, r: &Request) -> CoreResult<()> {
    let text = serde_json::to_string(r).map_err(failed)?;
    if ch.send(Msg::Text(text)).await {
        Ok(())
    } else {
        Err(failed("connection closed"))
    }
}

async fn next_frame(ch: &mut Channel) -> CoreResult<Vec<u8>> {
    match timeout(STALL, ch.recv()).await {
        Ok(Some(Msg::Binary(m))) => Ok(m),
        Ok(Some(Msg::Text(_))) => Err(failed("the sharer refused")),
        Ok(None) => Err(failed("connection closed")),
        Err(_) => Err(failed("the sharer is silent")),
    }
}

async fn fetch_hashes(meta: &Meta, ch: &mut Channel) -> CoreResult<Vec<u8>> {
    request(ch, &Request::Hashes).await?;
    let mut hashes = Vec::new();
    while hashes.len() < meta.hashes_len() {
        let m = next_frame(ch).await?;
        let f = Frame::parse(&m)
            .filter(|f| f.kind == FrameKind::Hashes && f.offset as usize == hashes.len())
            .ok_or_else(|| failed("invalid list of pieces"))?;
        hashes.extend_from_slice(f.data);
    }
    if !meta.hashes_ok(&hashes) {
        return Err(failed("the list of pieces was substituted"));
    }
    Ok(hashes)
}

/// Downloads pieces from one connection while there is something to download.
async fn fetch(job: &Job, mut ch: Channel) -> CoreResult<()> {
    let meta = &job.meta;
    if !job.ready.initialized() {
        let hashes = fetch_hashes(meta, &mut ch).await?;
        job.ready
            .get_or_try_init(|| async {
                let (m, dir) = (meta.clone(), job.dir.clone());
                let (hashes, part, missing) = blocking(move || {
                    let (part, missing) = Part::open(&dir, &m, &hashes)?;
                    Ok((hashes, part, missing))
                })
                .await?;
                let mut s = job.state();
                s.left = u32::try_from(missing.len()).unwrap_or(u32::MAX);
                s.todo = missing.into();
                s.part = Some(part);
                drop(s);
                Ok::<_, CoreError>(hashes)
            })
            .await?;
        job.changed.notify_waiters();
    }
    let hashes = job.ready.get().ok_or_else(|| failed("no hashes"))?;
    let mut taken = Taken {
        job,
        pieces: HashMap::new(),
    };
    loop {
        while taken.pieces.len() < REQUESTS_MAX {
            let Some(i) = job.state().todo.pop_front() else {
                break;
            };
            taken
                .pieces
                .insert(i, Vec::with_capacity(meta.piece_len(i)));
            request(&ch, &Request::Get { i }).await?;
        }
        if taken.pieces.is_empty() {
            if job.is_done() {
                return Ok(());
            }
            // The last pieces are with other connections: one of them may break.
            tokio::time::sleep(PROGRESS_EVERY).await;
            continue;
        }
        let m = next_frame(&mut ch).await?;
        let f = Frame::parse(&m)
            .filter(|f| f.kind == FrameKind::Piece)
            .ok_or_else(|| failed("invalid frame"))?;
        let full = meta.piece_len(f.index);
        let buf = taken
            .pieces
            .get_mut(&f.index)
            .filter(|b| f.offset as usize == b.len() && b.len() + f.data.len() <= full)
            .ok_or_else(|| failed("invalid piece"))?;
        buf.extend_from_slice(f.data);
        {
            let mut s = job.state();
            s.speed.add(f.data.len());
            s.total.bytes += f.data.len() as u64;
        }
        if buf.len() < full {
            continue;
        }
        let i = f.index;
        if !pieces::piece_ok(hashes, i, buf) {
            return Err(failed("a piece does not match its hash"));
        }
        // Writing a megabyte to a file takes less than passing it to another thread.
        {
            let mut s = job.state();
            s.part
                .as_mut()
                .ok_or_else(|| failed("the download was stopped"))?
                .write(meta, i, buf)?;
            s.left -= 1;
        }
        taken.pieces.remove(&i);
        if job.is_done() {
            job.changed.notify_waiters();
        }
    }
}

/// A message with a direct file is not forwarded: its sender shares it.
pub(super) fn is_forwardable(body: &Value) -> bool {
    !is_disappearing(body) && body.get("content").is_none_or(|c| c.get("p2p").is_none())
}
