//! The only way out of an extension. Every request comes here, and here it is decided whether the
//! person has allowed it. There is no request for permissions, other extensions, settings of the app,
//! keys, files or lists of chats and people, so no extension can ask for them.

use std::collections::HashMap;
use std::sync::mpsc::Sender;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};

use serde_json::{Map, Value, json};

use super::manifest::Permission;
use super::net;
use super::worker::{Job, Program};
use super::{Chats, Update};

/// What an extension keeps between starts, for the whole app and for one chat.
const APP_STORE_MAX: usize = 256 << 10;
const CHAT_STORE_MAX: usize = 64 << 10;

const TEXT_MAX: usize = 4000;
const NOTE_MAX: usize = 4000;
const WINDOW_MAX: usize = 1 << 20;
const TIMERS_MAX: usize = 20;
const TIMER_MIN: u64 = 50;

/// How many requests of a kind are answered in a minute.
fn limit(op: &str) -> u32 {
    match op {
        "send" => 10,
        "react" | "fetch" => 60,
        "toast" | "note" | "draft" => 30,
        "store.set" => 300,
        "look" | "panel" | "mode" => 60,
        // A slider or a pad under the mouse.
        "window" | "voice" | "control" | "effect" | "feel" => 3600,
        _ => 6000,
    }
}

#[derive(Default)]
pub struct Limits(HashMap<String, (Option<Instant>, u32)>);

impl Limits {
    fn pass(&mut self, op: &str) -> bool {
        let (since, count) = self.0.entry(op.to_owned()).or_default();
        if since.is_none_or(|s| s.elapsed() > Duration::from_secs(60)) {
            *since = Some(Instant::now());
            *count = 0;
        }
        *count += 1;
        *count <= limit(op)
    }
}

pub struct Timer {
    pub id: u64,
    pub at: Instant,
    pub every: Option<Duration>,
}

/// The door of one copy: of the app (`room` is `None`) or of one chat.
pub struct Door {
    pub program: Arc<Program>,
    pub room: Option<String>,
    pub chats: Option<Arc<dyn Chats>>,
    pub timers: Arc<Mutex<Vec<Timer>>>,
    pub jobs: Sender<Job>,
    pub store: Option<Map<String, Value>>,
}

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

type Answer = Result<Value, String>;

impl Door {
    pub fn answer(&mut self, request: &Value) -> Value {
        match self.decide(request) {
            Ok(value) => json!({ "value": value }),
            Err(error) => json!({ "error": error }),
        }
    }

    fn decide(&mut self, r: &Value) -> Answer {
        let op = r["op"].as_str().unwrap_or("");
        if !lock(&self.program.limits).pass(op) {
            return Err(format!("too many requests \"{op}\" in a minute"));
        }
        match op {
            "log" => self.note_down("log", r["text"].as_str().unwrap_or("")),
            "error" => self.note_down("error", r["text"].as_str().unwrap_or("")),
            "timer" => self.timer(r),
            "untimer" => {
                lock(&self.timers).retain(|t| Some(t.id) != r["id"].as_u64());
                Ok(Value::Null)
            }
            "store.get" => {
                let key = r["key"].as_str().unwrap_or("");
                Ok(self.store().get(key).cloned().unwrap_or(Value::Null))
            }
            "store.set" => self.keep(r),
            "toast" => self.tell("toast", json!(clipped(r["text"].as_str(), 300))),
            "fetch" => self.fetch(r),
            "look" | "effect" | "feel" | "mode" => {
                self.only_app()?;
                self.needs(Permission::Look)?;
                self.tell(op, r["value"].clone())
            }
            "voice" => {
                self.only_app()?;
                self.needs(Permission::Voice)?;
                self.tell(op, r["value"].clone())
            }
            "control" => {
                self.only_app()?;
                self.needs(Permission::Control)?;
                self.tell(op, r["value"].clone())
            }
            // Drawn by the app from plain fields: the extension cannot look like anything else there.
            "window" | "panel" => {
                self.only_app()?;
                self.tell(op, r["value"].clone())
            }
            "react" => {
                let (room, chats) = self.in_chat(Permission::ChatReact)?;
                let message = message_id(r)?;
                let emoji = r["emoji"].as_str().unwrap_or("").trim();
                // The size of the longest emoji (a family, a flag).
                if emoji.is_empty() || emoji.len() > 48 || emoji.chars().any(char::is_alphanumeric)
                {
                    return Err("a reaction is one emoji".into());
                }
                chats.react(room, message, emoji)?;
                self.program
                    .journal("react", &format!("{emoji} {}", chats.title(room)));
                Ok(Value::Null)
            }
            "send" => {
                let (room, chats) = self.in_chat(Permission::ChatSend)?;
                let text = r["text"].as_str().unwrap_or("").trim();
                if text.is_empty() || text.chars().count() > TEXT_MAX {
                    return Err(format!("a message is 1-{TEXT_MAX} characters"));
                }
                let reply = r["reply"].as_str().map(str::to_owned);
                chats.send(room, text, reply, &self.program.name())?;
                self.program.journal("send", &chats.title(room));
                Ok(Value::Null)
            }
            "note" => {
                self.only_chat()?;
                let value = json!({
                    "message": message_id(r)?,
                    "text": clipped(r["text"].as_str(), NOTE_MAX),
                });
                self.tell(op, value)
            }
            "draft" => {
                self.only_chat()?;
                self.tell(op, json!(clipped(r["text"].as_str(), TEXT_MAX)))
            }
            _ => Err(format!("there is no request \"{op}\"")),
        }
    }

    fn note_down(&self, kind: &str, text: &str) -> Answer {
        self.program.journal(kind, &clipped(Some(text), 2000));
        Ok(Value::Null)
    }

    fn needs(&self, p: Permission) -> Result<(), String> {
        if self.program.manifest.needs(p) {
            return Ok(());
        }
        let name = serde_json::to_value(p).unwrap_or_default();
        Err(format!("needs the permission {name} in the header"))
    }

    fn only_app(&self) -> Result<(), String> {
        self.room
            .is_none()
            .then_some(())
            .ok_or_else(|| "only in koksha.app".into())
    }

    fn only_chat(&self) -> Result<&str, String> {
        self.room
            .as_deref()
            .ok_or_else(|| "only in koksha.chat".into())
    }

    /// Acting in the own chat, and only if the person has turned the extension on there.
    fn in_chat(&self, p: Permission) -> Result<(&str, &Arc<dyn Chats>), String> {
        let room = self.only_chat()?;
        self.needs(p)?;
        if !self.program.works_in(room) {
            return Err("the person has not turned the extension on in this chat".into());
        }
        let chats = self.chats.as_ref().ok_or("no account")?;
        Ok((room, chats))
    }

    fn tell(&self, kind: &str, value: Value) -> Answer {
        let json = value.to_string();
        if json.len() > WINDOW_MAX {
            return Err("larger than 1 MB".into());
        }
        self.program.tell(Update {
            extension: self.program.id.clone(),
            room_id: self.room.clone(),
            kind: kind.to_owned(),
            json,
        });
        Ok(Value::Null)
    }

    fn timer(&self, r: &Value) -> Answer {
        let id = r["id"].as_u64().ok_or("no id")?;
        let wait = Duration::from_millis(r["ms"].as_u64().unwrap_or(0).max(TIMER_MIN));
        let mut timers = lock(&self.timers);
        if timers.len() >= TIMERS_MAX {
            return Err(format!("at most {TIMERS_MAX} timers at once"));
        }
        let at = Instant::now()
            .checked_add(wait)
            .ok_or("the timer is too long")?;
        timers.push(Timer {
            id,
            at,
            every: (r["repeat"] == true).then_some(wait),
        });
        Ok(Value::Null)
    }

    fn store(&mut self) -> &mut Map<String, Value> {
        self.store.get_or_insert_with(|| {
            let saved = match (&self.room, &self.chats) {
                (None, _) => self.program.load(),
                (Some(room), Some(chats)) => chats.load(&self.program.id, room),
                _ => None,
            };
            saved
                .and_then(|b| serde_json::from_slice(&b).ok())
                .unwrap_or_default()
        })
    }

    fn keep(&mut self, r: &Value) -> Answer {
        let key = r["key"].as_str().unwrap_or("").to_owned();
        let mut store = self.store().clone();
        match &r["value"] {
            Value::Null => store.remove(&key),
            v => store.insert(key, v.clone()),
        };
        let bytes = Value::Object(store.clone()).to_string().into_bytes();
        let max = if self.room.is_some() {
            CHAT_STORE_MAX
        } else {
            APP_STORE_MAX
        };
        if bytes.len() > max {
            return Err(format!("the storage is larger than {} KB", max >> 10));
        }
        match (&self.room, &self.chats) {
            (None, _) => self.program.save(&bytes)?,
            (Some(room), Some(chats)) => chats.save(&self.program.id, room, &bytes)?,
            _ => {}
        }
        self.store = Some(store);
        Ok(Value::Null)
    }

    fn fetch(&self, r: &Value) -> Answer {
        let hosts = &self.program.manifest.hosts;
        let request = net::Request::read(r, hosts)?;
        self.program.journal("fetch", request.host());
        let (id, room, jobs, hosts) = (
            r["id"].clone(),
            self.room.clone(),
            self.jobs.clone(),
            hosts.clone(),
        );
        crate::client::runtime().spawn(async move {
            let mut event = net::fetch(request, hosts).await;
            event["type"] = json!("net");
            event["id"] = id;
            let _ = jobs.send(Job::Event { room, event });
        });
        Ok(Value::Null)
    }
}

fn message_id(r: &Value) -> Result<&str, String> {
    r["message"].as_str().ok_or_else(|| "no message".into())
}

fn clipped(text: Option<&str>, max: usize) -> String {
    text.unwrap_or("").chars().take(max).collect()
}
