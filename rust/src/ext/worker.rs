//! A running extension: its own thread with a copy for the app and a copy for every chat it works
//! in. Copies share nothing, so what was read in one chat cannot come out in another.

use std::collections::{HashMap, HashSet};
use std::path::PathBuf;
use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Instant;

use serde_json::{Map, Value, json};
use sha2::{Digest, Sha256};

use super::door::{Door, Limits, Timer};
use super::manifest::{FieldKind, Manifest};
use super::vm::{Stopped, Vm};
use super::{Chats, Entry, Fresh, Tell, Update};

const LIBRARY: &str = include_str!("lib.js");

/// Copies alive at once; the one not needed for the longest time makes room.
const COPIES_MAX: usize = 12;

/// After so many crashes the extension is turned off.
const CRASHES_MAX: u32 = 3;

const JOURNAL_MAX: usize = 200;

/// What the person can change while the extension runs.
#[derive(Debug, Clone, Default)]
pub struct Chosen {
    pub settings: Map<String, Value>,
    pub all_chats: bool,
    pub chats: HashSet<String>,
}

pub struct Program {
    /// `official/snow`, `local/snow`, `anna@example.org/snow`.
    pub id: String,
    pub manifest: Manifest,
    pub source: String,
    pub language: String,
    /// Makes nicknames of people different on every device.
    pub salt: String,
    pub file: PathBuf,
    pub live: Mutex<Chosen>,
    pub limits: Mutex<Limits>,
    pub journal: Arc<Mutex<Vec<Entry>>>,
    pub tell: Tell,
}

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

impl Program {
    pub fn name(&self) -> String {
        self.manifest.name.get("en").to_owned()
    }

    pub fn tell(&self, u: Update) {
        (self.tell)(u);
    }

    pub fn works_in(&self, room: &str) -> bool {
        let live = lock(&self.live);
        (live.all_chats && !self.manifest.leaks_chats()) || live.chats.contains(room)
    }

    /// People have no addresses for extensions, only nicknames.
    pub fn nickname(&self, address: &str) -> String {
        let hash = Sha256::digest(format!("{}\n{}\n{address}", self.salt, self.id));
        hash[..8].iter().map(|b| format!("{b:02x}")).collect()
    }

    /// Settings as the extension sees them.
    fn settings(&self) -> Value {
        let live = lock(&self.live);
        self.manifest
            .settings
            .iter()
            .map(|f| {
                let v = f.fit(live.settings.get(&f.key));
                let v = match (f.kind, v.as_str()) {
                    (FieldKind::Person, Some(address)) => json!(self.nickname(address)),
                    _ => v,
                };
                (f.key.clone(), v)
            })
            .collect::<Map<_, _>>()
            .into()
    }

    /// The list for the person: what the extension did (without texts of messages).
    pub fn journal(&self, kind: &str, text: &str) {
        let mut j = lock(&self.journal);
        if j.len() >= JOURNAL_MAX {
            j.remove(0);
        }
        j.push(Entry {
            ts: crate::store::now_ms(),
            kind: kind.to_owned(),
            text: text.to_owned(),
        });
    }

    pub fn load(&self) -> Option<Vec<u8>> {
        std::fs::read(&self.file).ok()
    }

    pub fn save(&self, bytes: &[u8]) -> Result<(), String> {
        if let Some(dir) = self.file.parent() {
            std::fs::create_dir_all(dir).map_err(|e| e.to_string())?;
        }
        std::fs::write(&self.file, bytes).map_err(|e| e.to_string())
    }

    fn message(&self, m: &Fresh) -> Value {
        json!({
            "id": m.id,
            "text": m.text,
            "mine": m.mine,
            "author": { "id": self.nickname(&m.sender), "name": m.sender_name },
            "time": m.ts,
            "files": m.files,
            "sticker": m.sticker,
            "missed": m.missed,
        })
    }
}

pub enum Job {
    /// Something for one copy; a chat copy starts when it is needed.
    Event {
        room: Option<String>,
        event: Value,
    },
    Message(Fresh),
    Action {
        action: String,
        message: Fresh,
    },
    Settings,
    /// Another account: its chats are other ones.
    Chats(Option<Arc<dyn Chats>>),
    Stop,
}

pub struct Worker {
    pub program: Arc<Program>,
    jobs: Sender<Job>,
}

impl Worker {
    pub fn start(program: Program, chats: Option<Arc<dyn Chats>>) -> Self {
        let program = Arc::new(program);
        let (jobs, inbox) = mpsc::channel();
        let run = Run {
            program: program.clone(),
            chats,
            jobs: jobs.clone(),
            copies: HashMap::new(),
            crashes: 0,
        };
        let started = std::thread::Builder::new()
            .name("koksha-extension".into())
            // The interpreter goes deep into the stack on nested calls.
            .stack_size(8 << 20)
            .spawn(move || run.work(&inbox));
        if let Err(e) = started {
            program.journal("error", &e.to_string());
        }
        Self { program, jobs }
    }

    pub fn tell(&self, job: Job) {
        let _ = self.jobs.send(job);
    }
}

impl Drop for Worker {
    fn drop(&mut self) {
        self.tell(Job::Stop);
    }
}

struct Copy {
    vm: Vm,
    timers: Arc<Mutex<Vec<Timer>>>,
    used: Instant,
}

struct Run {
    program: Arc<Program>,
    chats: Option<Arc<dyn Chats>>,
    jobs: Sender<Job>,
    copies: HashMap<Option<String>, Copy>,
    crashes: u32,
}

impl Run {
    fn work(mut self, inbox: &Receiver<Job>) {
        self.wake(None);
        while self.crashes < CRASHES_MAX {
            let job = match self.next_timer() {
                Some(at) => {
                    match inbox.recv_timeout(at.saturating_duration_since(Instant::now())) {
                        Err(RecvTimeoutError::Timeout) => {
                            self.ring();
                            continue;
                        }
                        other => other.ok(),
                    }
                }
                None => inbox.recv().ok(),
            };
            match job {
                None | Some(Job::Stop) => return,
                Some(job) => self.take(job),
            }
        }
        // Whoever listens turns the extension off and says why.
        self.program.tell(Update {
            extension: self.program.id.clone(),
            room_id: None,
            kind: "crashed".into(),
            json: Value::Null.to_string(),
        });
    }

    fn take(&mut self, job: Job) {
        match job {
            Job::Event { room, event } => self.event(room, &event),
            Job::Message(m) => {
                if self.program.works_in(&m.room_id) {
                    let event = json!({ "type": "message", "value": self.program.message(&m) });
                    self.event(Some(m.room_id), &event);
                }
            }
            Job::Action { action, message: m } => {
                let message = self.program.message(&m);
                let event = json!({ "type": "action", "action": action, "message": message });
                self.event(Some(m.room_id), &event);
            }
            Job::Settings => {
                let event = json!({ "type": "settings", "settings": self.program.settings() });
                // Chats where it was turned off are forgotten.
                let program = self.program.clone();
                self.copies
                    .retain(|room, _| room.as_ref().is_none_or(|r| program.works_in(r)));
                let rooms: Vec<_> = self.copies.keys().cloned().collect();
                for room in rooms {
                    self.event(room, &event);
                }
            }
            Job::Chats(chats) => {
                self.copies.retain(|room, _| room.is_none());
                self.chats = chats;
            }
            Job::Stop => {}
        }
    }

    fn next_timer(&self) -> Option<Instant> {
        self.copies
            .values()
            .filter_map(|c| lock(&c.timers).iter().map(|t| t.at).min())
            .min()
    }

    fn ring(&mut self) {
        let now = Instant::now();
        let mut due = Vec::new();
        for (room, copy) in &self.copies {
            lock(&copy.timers).retain_mut(|t| {
                if t.at > now {
                    return true;
                }
                due.push((room.clone(), t.id));
                match t.every {
                    Some(every) => {
                        t.at = now + every;
                        true
                    }
                    None => false,
                }
            });
        }
        for (room, id) in due {
            self.event(room, &json!({ "type": "timer", "id": id }));
        }
    }

    fn event(&mut self, room: Option<String>, event: &Value) {
        if !self.wake(room.clone()) {
            return;
        }
        let Some(copy) = self.copies.get_mut(&room) else {
            return;
        };
        copy.used = Instant::now();
        if let Err(Stopped(why)) = copy.vm.event(event) {
            self.crashed(&room, &why);
        }
    }

    fn crashed(&mut self, room: &Option<String>, why: &str) {
        self.copies.remove(room);
        self.crashes += 1;
        self.program.journal("error", why);
        // The app copy gets another chance at once, a chat one with the next message.
        if room.is_none() && self.crashes < CRASHES_MAX {
            self.wake(None);
        }
    }

    /// Makes the copy if it is not there. `false`: it cannot run.
    fn wake(&mut self, room: Option<String>) -> bool {
        if self.copies.contains_key(&room) {
            return true;
        }
        if self.copies.len() >= COPIES_MAX
            && let Some(old) = self
                .copies
                .iter()
                .filter(|(r, _)| r.is_some())
                .min_by_key(|(_, c)| c.used)
                .map(|(r, _)| r.clone())
        {
            self.copies.remove(&old);
        }
        match self.make(room.clone()) {
            Ok(copy) => {
                self.copies.insert(room, copy);
                true
            }
            Err(Stopped(why)) => {
                self.crashed(&room, &why);
                false
            }
        }
    }

    fn make(&self, room: Option<String>) -> Result<Copy, Stopped> {
        let timers = Arc::new(Mutex::new(Vec::new()));
        let start = json!({
            "mode": if room.is_some() { "chat" } else { "app" },
            "kind": room.as_ref().zip(self.chats.as_ref()).map(|(r, c)| c.kind(r)),
            "language": self.program.language,
            "version": self.program.manifest.version,
            "settings": self.program.settings(),
        });
        let mut door = Door {
            program: self.program.clone(),
            room,
            chats: self.chats.clone(),
            timers: timers.clone(),
            jobs: self.jobs.clone(),
            store: None,
        };
        let mut vm = Vm::new(Box::new(move |r| door.answer(&r)))?;
        vm.load(&format!(
            "globalThis.__start = {};",
            json!(start.to_string())
        ))?;
        vm.load(LIBRARY)?;
        vm.load(&self.program.source)?;
        Ok(Copy {
            vm,
            timers,
            used: Instant::now(),
        })
    }
}

/// How long a test waits for an extension.
#[cfg(test)]
pub const PATIENCE: std::time::Duration = std::time::Duration::from_secs(20);
