//! Deleting messages. Many at once look like one step: own ones leave the timeline before the server
//! answers, deletions that come from others one after another are shown together.

use std::collections::{HashMap, HashSet};
use std::sync::MutexGuard;
use std::time::Duration;

use futures_util::future::join_all;

use super::{Client, ClientUpdate, UpdateKind};
use crate::error::{CoreError, CoreResult, ErrorCode};

/// How long to wait for the next deletion before showing them, and how many times at most.
const GATHER: Duration = Duration::from_millis(250);
const GATHER_STEPS: u32 = 8;

/// Deletions sent at the same time.
const AT_ONCE: usize = 8;

/// The server limits events per 10 seconds: a refused deletion is repeated.
const RETRY: Duration = Duration::from_secs(3);
const RETRIES: u32 = 40;

#[derive(Default)]
pub(super) struct Deletions {
    /// Being deleted by me, not confirmed by the stream yet: not shown.
    hidden: HashSet<String>,
    /// Deleted, but the interface does not know yet (room → events).
    gathered: HashMap<String, Vec<String>>,
}

impl Client {
    fn deletions(&self) -> MutexGuard<'_, Deletions> {
        self.inner
            .deletions
            .lock()
            .unwrap_or_else(|e| e.into_inner())
    }

    /// Messages that are being deleted right now.
    pub(super) fn hidden_messages(&self) -> HashSet<String> {
        self.deletions().hidden.clone()
    }

    /// Delete messages (own ones; in a group an admin can delete any). They leave the timeline at
    /// once; the ones that could not be deleted come back, and the first error is returned.
    pub async fn delete_messages(&self, room_id: &str, targets: Vec<String>) -> CoreResult<()> {
        self.deletions().hidden.extend(targets.iter().cloned());
        self.emit(ClientUpdate::timeline(room_id));
        let mut failed = None;
        for part in targets.chunks(AT_ONCE) {
            let sent = join_all(part.iter().map(|t| self.delete_patiently(room_id, t))).await;
            for (target, result) in part.iter().zip(sent) {
                if let Err(e) = result {
                    self.deletions().hidden.remove(target);
                    failed.get_or_insert(e);
                }
            }
        }
        match failed {
            Some(e) => {
                self.emit(ClientUpdate::timeline(room_id));
                Err(e)
            }
            None => Ok(()),
        }
    }

    async fn delete_patiently(&self, room_id: &str, target: &str) -> CoreResult<()> {
        let limited = |e: &CoreError| e.api_code == Some(ErrorCode::RateLimited);
        let mut tries = 0;
        loop {
            match self.delete_message(room_id, target).await {
                Err(e) if limited(&e) && tries < RETRIES => {
                    tries += 1;
                    tokio::time::sleep(RETRY).await;
                }
                r => return r,
            }
        }
    }

    /// A message is erased on the device: the interface is told a little later, together with its
    /// neighbours.
    pub(super) fn message_deleted(&self, room_id: &str, event_id: &str) {
        let mut d = self.deletions();
        d.hidden.remove(event_id);
        let list = d.gathered.entry(room_id.to_owned()).or_default();
        list.push(event_id.to_owned());
        if list.len() > 1 {
            return;
        }
        drop(d);
        let (me, room) = (self.clone(), room_id.to_owned());
        super::runtime().spawn(async move { me.show_deletions(&room).await });
    }

    /// Someone's account is deleted (spec 09 §9.5), possibly my own from another device.
    pub(super) fn account_deleted(&self, user: &str, erased: bool) -> CoreResult<()> {
        if user == self.inner.me {
            self.emit(ClientUpdate::of(UpdateKind::LoggedOut));
            return Ok(());
        }
        self.mark_deleted(user)?;
        if erased {
            for (room, event) in self.inner.store.erase_sender(user)? {
                self.message_deleted(&room, &event);
            }
        }
        Ok(())
    }

    /// The timeline update after a deletion will come by itself.
    pub(super) fn deletions_gathered(&self, room_id: &str) -> bool {
        self.deletions().gathered.contains_key(room_id)
    }

    async fn show_deletions(&self, room_id: &str) {
        let count = || self.deletions().gathered.get(room_id).map_or(0, Vec::len);
        let mut before = count();
        for _ in 0..GATHER_STEPS {
            tokio::time::sleep(GATHER).await;
            let now = count();
            if now == before {
                break;
            }
            before = now;
        }
        let ids = self
            .deletions()
            .gathered
            .remove(room_id)
            .unwrap_or_default();
        self.emit(ClientUpdate {
            room_id: Some(room_id.to_owned()),
            body: Some(ids.join("\n")),
            ..ClientUpdate::of(UpdateKind::MessageDeleted)
        });
        self.emit(ClientUpdate::pins(room_id));
        self.emit(ClientUpdate::timeline(room_id));
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
    }
}
