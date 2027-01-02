//! The list of extensions of this device: what is installed, what the person has allowed, and the
//! ones that run.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex, MutexGuard};

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value, json};
use sha2::{Digest, Sha256};
use tokio::sync::broadcast;

use super::door::Limits;
use super::manifest::{Manifest, Permission, version_parts};
use super::worker::{Chosen, Job, Program, Worker};
use super::{Chats, Entry, Fresh, Update};
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Extensions that come with the app.
const OFFICIAL: &[&str] = &[
    include_str!("../../extensions/reactions.js"),
    include_str!("../../extensions/looks.js"),
    include_str!("../../extensions/ragemode.js"),
    include_str!("../../extensions/stereo.js"),
    include_str!("../../extensions/control.js"),
    // Only there the core processes the microphone.
    #[cfg(any(windows, test))]
    include_str!("../../extensions/microphone.js"),
    include_str!("../../extensions/weather.js"),
    include_str!("../../extensions/translator.js"),
    // Drawings are laid over the screen only there, see `overlay::supported`.
    #[cfg(any(windows, test))]
    include_str!("../../extensions/obs.js"),
];

const OFFICIAL_ID: &str = "official";
const OWN_ID: &str = "local";
const WITHDRAWN: &str = "withdrawn by the administrator of the server";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Origin {
    /// A part of the app.
    Official,
    /// From a file on this device.
    Own,
    /// From the catalogue of a server.
    Public,
}

/// An extension for the interface.
#[derive(Debug, Clone)]
pub struct Item {
    pub id: String,
    pub origin: Origin,
    /// Who published it (an address), for [`Origin::Public`].
    pub publisher: Option<String>,
    pub manifest: Manifest,
    pub enabled: bool,
    /// The person has agreed to everything it needs now.
    pub allowed: bool,
    pub running: bool,
    /// Turned on, but resting until the person turns its switch in the title bar.
    pub paused: bool,
    /// The switch in the title bar is not shown.
    pub switch_hidden: bool,
    /// Why it was turned off.
    pub problem: Option<String>,
    /// A newer version in the catalogue.
    pub update: Option<String>,
    /// A server administrator has taken it away as harmful: it does not run any more.
    pub withdrawn: bool,
    pub all_chats: bool,
    pub chats: Vec<String>,
    pub values: Map<String, Value>,
}

/// Whose extension it is, for ones from the catalogue. Checked by `client::catalogue`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Publisher {
    pub address: String,
    /// Their identity key: later versions are checked with the one seen first.
    pub key: String,
    /// When the newest list of helpers was signed.
    pub team_at: i64,
}

/// What is known about an installed one before an update.
#[derive(Debug, Clone, Default)]
pub struct Known {
    pub key: Option<String>,
    pub team_at: i64,
    pub version: Option<String>,
}

/// What the person has chosen for one extension.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default)]
struct Saved {
    /// SHA-256 of the file; official ones have none.
    source: Option<String>,
    publisher: Option<String>,
    publisher_key: Option<String>,
    team_at: i64,
    withdrawn: bool,
    enabled: bool,
    paused: bool,
    switch_hidden: bool,
    /// [`Manifest::consent`] the person has agreed to.
    consent: Option<String>,
    all_chats: bool,
    chats: BTreeSet<String>,
    values: Map<String, Value>,
    salt: String,
    problem: Option<String>,
}

#[derive(Debug, Default, Serialize, Deserialize)]
#[serde(default)]
struct Installed {
    extensions: BTreeMap<String, Saved>,
    /// The app is starting. If it is still here at the next start, the previous one has failed.
    starting: bool,
}

struct Inner {
    dir: PathBuf,
    language: String,
    state: Installed,
    /// Extensions are held back after a failed start, until the person turns them on.
    held: bool,
    chats: Option<Arc<dyn Chats>>,
    /// Files by id, already read.
    sources: BTreeMap<String, (String, Manifest)>,
    running: HashMap<String, Worker>,
    journals: HashMap<String, Arc<Mutex<Vec<Entry>>>>,
    /// Newer versions in the catalogue, by id.
    updates: HashMap<String, String>,
}

#[derive(Clone)]
pub struct Extensions {
    inner: Arc<Mutex<Inner>>,
    updates: broadcast::Sender<Update>,
    /// What the extensions have said since the start, for the first listener: they start before the
    /// interface can listen, and a look told then would be lost.
    early: Arc<Mutex<Option<broadcast::Receiver<Update>>>>,
}

fn wrong(text: impl Into<String>) -> CoreError {
    CoreError::new(CoreErrorKind::Extension, text)
}

fn write(path: &Path, bytes: &[u8]) -> CoreResult<()> {
    let io = |e: std::io::Error| CoreError::new(CoreErrorKind::Io, e.to_string());
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir).map_err(io)?;
    }
    // A file cut in the middle would lose what the person has chosen.
    let fresh = path.with_extension("new");
    std::fs::write(&fresh, bytes).map_err(io)?;
    std::fs::rename(&fresh, path).map_err(io)
}

fn hash(text: &str) -> String {
    Sha256::digest(text)
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect()
}

impl Inner {
    fn read(dir: &Path, language: String, official: &[&str]) -> Self {
        let state: Installed = std::fs::read(dir.join("state.json"))
            .ok()
            .and_then(|b| serde_json::from_slice(&b).ok())
            .unwrap_or_default();
        let mut sources = BTreeMap::new();
        for source in official {
            if let Ok(m) = Manifest::parse(source) {
                sources.insert(format!("{OFFICIAL_ID}/{}", m.id), ((*source).to_owned(), m));
            }
        }
        for (id, saved) in &state.extensions {
            let Some(name) = &saved.source else { continue };
            // A file changed behind the app's back is not what the person has agreed to.
            let file = std::fs::read_to_string(dir.join(format!("{name}.js")))
                .ok()
                .filter(|s| hash(s) == *name);
            if let Some(source) = file
                && let Ok(m) = Manifest::parse(&source)
            {
                sources.insert(id.clone(), (source, m));
            }
        }
        Self {
            dir: dir.to_owned(),
            language,
            held: state.starting,
            state,
            chats: None,
            sources,
            running: HashMap::new(),
            journals: HashMap::new(),
            updates: HashMap::new(),
        }
    }

    fn save(&self) -> CoreResult<()> {
        let bytes = serde_json::to_vec_pretty(&self.state).map_err(|e| wrong(e.to_string()))?;
        write(&self.dir.join("state.json"), &bytes)
    }

    fn manifest(&self, id: &str) -> CoreResult<&Manifest> {
        self.sources
            .get(id)
            .map(|(_, m)| m)
            .ok_or_else(|| wrong("there is no such extension"))
    }

    fn change(&mut self, id: &str) -> CoreResult<&mut Saved> {
        self.manifest(id)?;
        let saved = self.state.extensions.entry(id.to_owned()).or_default();
        if saved.salt.is_empty() {
            saved.salt = crate::crypto::random_id();
        }
        Ok(saved)
    }

    fn allowed(&self, id: &str) -> bool {
        let consent = self.sources.get(id).map(|(_, m)| m.consent());
        consent.is_some()
            && self
                .state
                .extensions
                .get(id)
                .is_some_and(|s| s.consent == consent)
    }

    fn live(saved: &Saved) -> Chosen {
        Chosen {
            settings: saved.values.clone(),
            all_chats: saved.all_chats,
            chats: saved.chats.iter().cloned().collect(),
        }
    }

    fn item(&self, id: &str, manifest: &Manifest) -> Item {
        let s = self.state.extensions.get(id).cloned().unwrap_or_default();
        Item {
            id: id.to_owned(),
            origin: if id.starts_with(&format!("{OFFICIAL_ID}/")) {
                Origin::Official
            } else if s.publisher.is_some() {
                Origin::Public
            } else {
                Origin::Own
            },
            publisher: s.publisher,
            enabled: s.enabled,
            allowed: self.allowed(id),
            running: self.running.contains_key(id),
            paused: s.paused,
            switch_hidden: s.switch_hidden,
            problem: s.problem,
            update: self.updates.get(id).cloned(),
            withdrawn: s.withdrawn,
            all_chats: s.all_chats,
            chats: s.chats.into_iter().collect(),
            values: manifest
                .settings
                .iter()
                .map(|f| (f.key.clone(), f.fit(s.values.get(&f.key))))
                .collect(),
            manifest: manifest.clone(),
        }
    }
}

impl Extensions {
    pub fn open(data_dir: &Path, language: &str) -> Self {
        Self::with_official(data_dir, language, OFFICIAL)
    }

    fn with_official(data_dir: &Path, language: &str, official: &[&str]) -> Self {
        let dir = data_dir.join("extensions");
        let inner = Inner::read(&dir, language.to_owned(), official);
        let (updates, early) = broadcast::channel(1024);
        let me = Self {
            inner: Arc::new(Mutex::new(inner)),
            updates,
            early: Arc::new(Mutex::new(Some(early))),
        };
        let any = {
            let mut i = me.lock();
            let any = !i.held && i.state.extensions.values().any(|s| s.enabled);
            if any {
                i.state.starting = true;
                // Not written: only the protection from a failed start is lost.
                i.save().ok();
            }
            any
        };
        if any {
            me.run_all();
        }
        me
    }

    fn lock(&self) -> MutexGuard<'_, Inner> {
        self.inner.lock().unwrap_or_else(|e| e.into_inner())
    }

    pub fn subscribe(&self) -> broadcast::Receiver<Update> {
        let early = self.early.lock().unwrap_or_else(|e| e.into_inner()).take();
        early.unwrap_or_else(|| self.updates.subscribe())
    }

    fn tell(&self, id: &str, kind: &str) {
        let _ = self.updates.send(Update {
            extension: id.to_owned(),
            room_id: None,
            kind: kind.to_owned(),
            json: "null".into(),
        });
    }

    /// The app works: the next start may run extensions too.
    pub fn started(&self) {
        let mut i = self.lock();
        if i.state.starting && !i.held {
            i.state.starting = false;
            i.save().ok();
        }
    }

    /// Extensions wait because the previous start has failed.
    pub fn held(&self) -> bool {
        self.lock().held
    }

    pub fn release(&self) -> CoreResult<()> {
        {
            let mut i = self.lock();
            i.held = false;
            i.state.starting = false;
            i.save()?;
        }
        self.run_all();
        self.tell("", "changed");
        Ok(())
    }

    fn run_all(&self) {
        let ids: Vec<String> = self.lock().sources.keys().cloned().collect();
        for id in ids {
            self.run(&id);
        }
    }

    /// Starts an extension if the person has turned it on and agreed to all it needs.
    fn run(&self, id: &str) {
        let mut i = self.lock();
        let Some(saved) = i.state.extensions.get(id).cloned() else {
            return;
        };
        if i.held
            || !saved.enabled
            || saved.paused
            || saved.withdrawn
            || !i.allowed(id)
            || i.running.contains_key(id)
        {
            return;
        }
        let Some((source, manifest)) = i.sources.get(id).cloned() else {
            return;
        };
        let me = self.clone();
        let program = Program {
            id: id.to_owned(),
            file: i.dir.join(format!("{}.json", hash(id))),
            source,
            language: i.language.clone(),
            salt: saved.salt.clone(),
            live: Mutex::new(Inner::live(&saved)),
            limits: Mutex::new(Limits::default()),
            journal: i.journals.entry(id.to_owned()).or_default().clone(),
            manifest,
            tell: Arc::new(move |u: Update| {
                if u.kind == "crashed" {
                    me.crashed(&u.extension);
                } else {
                    let _ = me.updates.send(u);
                }
            }),
        };
        let worker = Worker::start(program, i.chats.clone());
        i.running.insert(id.to_owned(), worker);
    }

    fn stop(&self, id: &str) {
        let was = self.lock().running.remove(id);
        if was.is_some() {
            self.tell(id, "stopped");
        }
    }

    fn crashed(&self, id: &str) {
        // Off and stopped at once: nobody sees it turned off and still running.
        let worker = {
            let mut i = self.lock();
            let why = i
                .journals
                .get(id)
                .and_then(|j| {
                    let j = j.lock().unwrap_or_else(|e| e.into_inner());
                    j.iter().rev().find(|e| e.kind == "error").cloned()
                })
                .map_or_else(String::new, |e| e.text);
            if let Some(s) = i.state.extensions.get_mut(id) {
                s.enabled = false;
                s.problem = Some(why);
            }
            i.save().ok();
            i.running.remove(id)
        };
        if worker.is_some() {
            self.tell(id, "stopped");
        }
        self.tell(id, "changed");
    }

    /// Another account or another language.
    pub fn set_chats_of_account(&self, chats: Option<Arc<dyn Chats>>) {
        let mut i = self.lock();
        i.chats = chats;
        for w in i.running.values() {
            w.tell(Job::Chats(i.chats.clone()));
        }
    }

    pub fn set_language(&self, language: &str) {
        let ids: Vec<String> = {
            let mut i = self.lock();
            if i.language == language {
                return;
            }
            i.language = language.to_owned();
            i.running.keys().cloned().collect()
        };
        for id in ids {
            self.stop(&id);
            self.run(&id);
        }
    }

    pub fn list(&self) -> Vec<Item> {
        let i = self.lock();
        i.sources.iter().map(|(id, (_, m))| i.item(id, m)).collect()
    }

    /// What a file is, without installing it. `allowed`: the person has already agreed to all of it
    /// for the previous version (never for own files: anyone could have given them).
    pub fn inspect(&self, source: &str, publisher: Option<&str>) -> CoreResult<Item> {
        let m = Manifest::parse(source).map_err(wrong)?;
        let id = format!("{}/{}", publisher.unwrap_or(OWN_ID), m.id);
        let i = self.lock();
        let mut item = i.item(&id, &m);
        item.allowed = publisher.is_some()
            && i.state
                .extensions
                .get(&id)
                .is_some_and(|s| s.consent.as_ref() == Some(&m.consent()));
        if let Some(p) = publisher {
            item.origin = Origin::Public;
            item.publisher = Some(p.to_owned());
        }
        Ok(item)
    }

    /// Installs a file or replaces the previous version. It stays off until the person agrees to what
    /// it needs; a new version that needs the same goes on working.
    pub fn install(&self, source: &str, publisher: Option<&Publisher>) -> CoreResult<String> {
        let manifest = Manifest::parse(source).map_err(wrong)?;
        let owner = publisher.map_or(OWN_ID, |p| p.address.as_str());
        let id = format!("{owner}/{}", manifest.id);
        self.stop(&id);
        {
            let mut i = self.lock();
            let name = hash(source);
            write(&i.dir.join(format!("{name}.js")), source.as_bytes())?;
            i.sources.insert(id.clone(), (source.to_owned(), manifest));
            let saved = i.change(&id)?;
            let old = saved.source.replace(name);
            saved.publisher = publisher.map(|p| p.address.clone());
            saved.publisher_key = publisher.map(|p| p.key.clone());
            saved.team_at = publisher.map_or(0, |p| p.team_at.max(saved.team_at));
            saved.problem = None;
            i.updates.remove(&id);
            i.drop_file(old);
            i.save()?;
        }
        self.run(&id);
        self.tell(&id, "changed");
        Ok(id)
    }

    pub fn remove(&self, id: &str) -> CoreResult<()> {
        self.stop(id);
        {
            let mut i = self.lock();
            if id.starts_with(&format!("{OFFICIAL_ID}/")) {
                return Err(wrong("official extensions are only turned off"));
            }
            i.sources.remove(id);
            let old = i.state.extensions.remove(id).and_then(|s| s.source);
            i.drop_file(old);
            std::fs::remove_file(i.dir.join(format!("{}.json", hash(id)))).ok();
            i.journals.remove(id);
            i.updates.remove(id);
            if let Some(c) = &i.chats {
                c.forget(id);
            }
            i.save()?;
        }
        self.tell(id, "changed");
        Ok(())
    }

    /// The person has read what the extension needs and pressed "Allow". `consent` is what the
    /// window has shown: if the extension has changed meanwhile, it has to be shown again.
    pub fn allow(&self, id: &str, consent: &str) -> CoreResult<()> {
        {
            let mut i = self.lock();
            if i.manifest(id)?.consent() != consent {
                return Err(wrong("the extension has changed"));
            }
            let leaks = i.manifest(id)?.leaks_chats();
            let saved = i.change(id)?;
            if saved.withdrawn {
                return Err(wrong(WITHDRAWN));
            }
            saved.consent = Some(consent.to_owned());
            saved.enabled = true;
            saved.paused = false;
            saved.problem = None;
            if leaks {
                saved.all_chats = false;
            }
            i.save()?;
        }
        self.run(id);
        self.tell(id, "changed");
        Ok(())
    }

    /// Turning on works only after [`Self::allow`].
    pub fn enable(&self, id: &str, on: bool) -> CoreResult<()> {
        {
            let mut i = self.lock();
            if on && !i.allowed(id) {
                return Err(wrong("not allowed yet"));
            }
            let saved = i.change(id)?;
            if on && saved.withdrawn {
                return Err(wrong(WITHDRAWN));
            }
            saved.enabled = on;
            saved.paused = false;
            saved.problem = None;
            i.save()?;
        }
        if on {
            self.run(id);
        } else {
            self.stop(id);
        }
        self.tell(id, "changed");
        Ok(())
    }

    /// The switch in the title bar: the extension rests, its settings and rights stay.
    pub fn pause(&self, id: &str, on: bool) -> CoreResult<()> {
        {
            let mut i = self.lock();
            i.change(id)?.paused = on;
            i.save()?;
        }
        if on {
            self.stop(id);
        } else {
            self.run(id);
        }
        self.tell(id, "changed");
        Ok(())
    }

    /// Whether its switch is in the title bar.
    pub fn show_switch(&self, id: &str, on: bool) -> CoreResult<()> {
        let mut i = self.lock();
        i.change(id)?.switch_hidden = !on;
        i.save()
    }

    /// Ones from the catalogue: `(owner, name)`.
    pub fn published(&self) -> Vec<(String, String)> {
        let i = self.lock();
        i.state
            .extensions
            .iter()
            .filter(|(_, s)| !s.withdrawn)
            .filter_map(|(id, s)| {
                let name = i.sources.get(id)?.1.id.clone();
                Some((s.publisher.clone()?, name))
            })
            .collect()
    }

    /// What to compare a new version with.
    pub fn known(&self, owner: &str, name: &str) -> Known {
        let i = self.lock();
        let id = format!("{owner}/{name}");
        let Some(s) = i.state.extensions.get(&id) else {
            return Known::default();
        };
        Known {
            key: s.publisher_key.clone(),
            team_at: s.team_at,
            version: i.sources.get(&id).map(|(_, m)| m.version.clone()),
        }
    }

    /// The catalogue has `version`. It is only shown: the person installs updates themselves.
    pub fn seen(&self, owner: &str, name: &str, version: &str) {
        let id = format!("{owner}/{name}");
        {
            let mut i = self.lock();
            let Ok(m) = i.manifest(&id) else { return };
            let newer = version_parts(version) > version_parts(&m.version);
            let before = if newer {
                i.updates.insert(id.clone(), version.to_owned())
            } else {
                i.updates.remove(&id)
            };
            if before.as_deref() == newer.then_some(version) {
                return;
            }
        }
        self.tell(&id, "changed");
    }

    /// A server administrator has found it harmful.
    pub fn withdraw(&self, owner: &str, name: &str) -> CoreResult<()> {
        let id = format!("{owner}/{name}");
        {
            let mut i = self.lock();
            let saved = i.change(&id)?;
            saved.withdrawn = true;
            saved.enabled = false;
            i.updates.remove(&id);
            i.save()?;
        }
        self.stop(&id);
        self.tell(&id, "changed");
        Ok(())
    }

    /// In which chats it works by itself.
    pub fn set_chats(&self, id: &str, all: bool, chats: Vec<String>) -> CoreResult<()> {
        if all && self.lock().manifest(id)?.leaks_chats() {
            return Err(wrong(
                "it reads messages and goes to the internet: choose chats one by one",
            ));
        }
        self.settle(id, |s| {
            s.all_chats = all;
            s.chats = chats.into_iter().collect();
        })
    }

    pub fn set_value(&self, id: &str, key: &str, value: Value) -> CoreResult<()> {
        let fits = self
            .lock()
            .manifest(id)?
            .settings
            .iter()
            .any(|f| f.key == key && f.fits(&value));
        if !fits {
            return Err(wrong("the value does not fit"));
        }
        self.settle(id, |s| {
            s.values.insert(key.to_owned(), value);
        })
    }

    /// A change the running extension hears about at once.
    fn settle(&self, id: &str, change: impl FnOnce(&mut Saved)) -> CoreResult<()> {
        {
            let mut i = self.lock();
            let saved = i.change(id)?;
            change(saved);
            let live = Inner::live(saved);
            i.save()?;
            if let Some(w) = i.running.get(id) {
                *w.program.live.lock().unwrap_or_else(|e| e.into_inner()) = live;
                w.tell(Job::Settings);
            }
        }
        self.tell(id, "changed");
        Ok(())
    }

    fn job(&self, id: &str, job: Job) {
        if let Some(w) = self.lock().running.get(id) {
            w.tell(job);
        }
    }

    /// A press in the window of the extension: `call` is the number of its function.
    pub fn ui(&self, id: &str, call: u64, args: Value) {
        let event = json!({ "type": "ui", "call": call, "args": args });
        self.job(id, Job::Event { room: None, event });
    }

    /// Something for the copy of the app: `button`, `call`, `close`, `control`.
    pub fn event(&self, id: &str, kind: &str, value: Value) {
        let known = match kind {
            "button" | "call" | "close" => true,
            "control" => {
                let i = self.lock();
                i.manifest(id).is_ok_and(|m| m.needs(Permission::Control))
            }
            _ => false,
        };
        if !known {
            return;
        }
        let event = json!({ "type": kind, "value": value });
        self.job(id, Job::Event { room: None, event });
    }

    pub fn is_running(&self) -> bool {
        !self.lock().running.is_empty()
    }

    pub fn command(&self, id: &str, room: &str, name: &str, args: &str) {
        let event = json!({ "type": "command", "name": name, "args": args });
        let room = Some(room.to_owned());
        self.job(id, Job::Event { room, event });
    }

    /// The person has pressed an item of the extension in the menu of a message.
    pub fn action(&self, id: &str, action: &str, message: Fresh) {
        let known = self
            .lock()
            .manifest(id)
            .is_ok_and(|m| m.actions.iter().any(|a| a.id == action));
        if known {
            let action = action.to_owned();
            self.job(id, Job::Action { action, message });
        }
    }

    /// A new message: goes to extensions that read this chat.
    pub fn message(&self, m: &Fresh) {
        for w in self.lock().running.values() {
            if w.program.manifest.needs(Permission::ChatRead) && w.program.works_in(&m.room_id) {
                w.tell(Job::Message(m.clone()));
            }
        }
    }

    pub fn journal(&self, id: &str) -> Vec<Entry> {
        let journal = self.lock().journals.get(id).cloned();
        journal.map_or_else(Vec::new, |j| {
            j.lock().unwrap_or_else(|e| e.into_inner()).clone()
        })
    }

    /// The text of an extension, for reading and publishing.
    pub fn source(&self, id: &str) -> Option<String> {
        self.lock().sources.get(id).map(|(s, _)| s.clone())
    }
}

impl Inner {
    fn drop_file(&self, name: Option<String>) {
        let Some(name) = name else { return };
        // The same file can be installed as an own and as a public one.
        let used = |s: &Saved| s.source.as_ref() == Some(&name);
        if !self.state.extensions.values().any(used) {
            std::fs::remove_file(self.dir.join(format!("{name}.js"))).ok();
        }
    }
}

#[cfg(test)]
#[path = "tests.rs"]
mod tests;
