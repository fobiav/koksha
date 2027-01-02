//! Room timeline: receiving and decrypting events, history, sending, edits, deletion, reactions,
//! reading.

use std::collections::{BTreeMap, BTreeSet};
use std::time::Duration;

use koksha_proto::room::{
    CallLog, DISAPPEAR_MAX_SECS, EventsPage, ReadRequest, RoomEvent, SendEventRequest,
    SendEventResponse, event_type,
};
use serde_json::{Value, json};

use super::types::MentionKind;
use super::{
    Attachment, CallLogItem, Client, ClientUpdate, Forwarded, ItemKind, MarkupSpan, ReactionGroup,
    ReactionUser, ReplyPreview, SendOptions, SendState, TimelineItem, TimelinePage, UpdateKind,
    markup, mentions,
};
use crate::crypto::random_id;
use crate::e2ee::session_of;
use crate::error::{CoreError, CoreErrorKind, CoreResult, ErrorCode};
use crate::net::Method;
use crate::store::{PendingRow, TimelineRow, now_ms};

const PAGE: u32 = 50;
/// Pages in a row with only closed messages (written before I came) that are looked through.
const CLOSED_PAGES: usize = 5;
const UNDECRYPTABLE: &str = "undecryptable";

/// A message whose key comes later than this is no news any more.
const LATE_KEY: i64 = 5 * 60 * 1000;

/// How long the queue of a room waits when the server answers "too often".
const SEND_PAUSE: Duration = Duration::from_secs(1);

/// Result of decryption: the content or the id of the session whose key is awaited.
struct Decoded {
    body: Option<Value>,
    session: Option<String>,
}

fn start_key(room_id: &str) -> String {
    format!("room.start.{room_id}")
}

pub(super) fn str_field<'a>(v: &'a Value, k: &str) -> Option<&'a str> {
    v.get(k).and_then(Value::as_str)
}

/// A part of the timeline as it is in the database.
struct Part {
    items: Vec<TimelineItem>,
    /// Those of them that are on the server.
    seen: usize,
    has_more: bool,
    /// The oldest event looked at, shown or not.
    oldest: Option<i64>,
    /// Something is not shown: it was written before I came.
    closed: bool,
}

impl Client {
    fn decrypt_or_wait(&self, ev: &RoomEvent, encrypted: &Value) -> Decoded {
        let probe = RoomEvent {
            content: encrypted.clone(),
            ..ev.clone()
        };
        match self.inner.crypto.decrypt_room(&probe) {
            Ok(Some(inner)) => Decoded {
                body: Some(inner),
                session: None,
            },
            Ok(None) => Decoded {
                body: None,
                session: session_of(encrypted),
            },
            Err(_) => Decoded {
                body: Some(json!({ "type": UNDECRYPTABLE })),
                session: None,
            },
        }
    }

    fn decode(&self, ev: &RoomEvent) -> Decoded {
        if ev.redacted {
            return Decoded {
                body: None,
                session: None,
            };
        }
        match ev.kind.as_str() {
            event_type::MESSAGE => self.decrypt_or_wait(ev, &ev.content),
            event_type::EDIT => {
                let enc = ev
                    .content
                    .get("new_content")
                    .cloned()
                    .unwrap_or(Value::Null);
                self.decrypt_or_wait(ev, &enc)
            }
            _ => Decoded {
                body: Some(json!({ "type": ev.kind, "content": ev.content })),
                session: None,
            },
        }
    }

    /// Saves an event from the server. `live`: it has just arrived (counts as unread).
    pub(super) async fn ingest(&self, ev: &RoomEvent, live: bool) -> CoreResult<()> {
        let mut d = self.decode(ev);
        let s = &self.inner.store;
        if !self.store_event(ev, &d)? {
            return Ok(());
        }
        // The key could come while the event was on its way into the database: whoever brought it
        // found nothing waiting for it.
        if d.body.is_none() && d.session.is_some() {
            d = self.decode(ev);
            if let Some(body) = &d.body {
                s.set_body(&ev.event_id, body)?;
            } else {
                self.ask_key_later(ev);
            }
        }
        self.apply_effects(ev, d.body.as_ref())?;
        let visible = matches!(ev.kind.as_str(), event_type::MESSAGE | event_type::MEMBER);
        s.touch_room(
            &ev.room_id,
            ev,
            live && visible && ev.sender != self.inner.me,
        )?;
        if ev.kind == event_type::MESSAGE {
            if let Some(missed) = &mut *self.missed() {
                missed.push(ev.clone());
                return Ok(());
            }
            if live {
                if ev.sender != self.inner.me && s.is_present(&ev.event_id)? {
                    self.notify(UpdateKind::Message, ev, d.body.as_ref());
                }
                self.tell_extensions(ev, d.body.as_ref(), false);
            }
        }
        Ok(())
    }

    fn missed(&self) -> std::sync::MutexGuard<'_, Option<Vec<RoomEvent>>> {
        self.inner.missed.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// From here the client receives what came without a connection. Those messages may have been
    /// read or deleted already, and this becomes known only when all of it has arrived.
    pub(super) fn start_catching_up(&self) {
        self.missed().get_or_insert_default();
    }

    /// The stream goes live: tell about the newest message still unread in every chat, rather one
    /// that calls me.
    pub(super) fn caught_up(&self) -> CoreResult<()> {
        let s = &self.inner.store;
        let mut told = std::collections::HashSet::new();
        let missed = self.missed().take().unwrap_or_default();
        let calls = |ev: &&RoomEvent| s.mention(&ev.event_id).ok().flatten().is_some();
        let newest = || missed.iter().rev();
        for ev in newest().filter(calls).chain(newest()) {
            let unread = ev.sender != self.inner.me
                && s.room(&ev.room_id)?.is_some_and(|r| ev.seq > r.read_seq);
            if !unread || !s.is_present(&ev.event_id)? || !told.insert(ev.room_id.clone()) {
                continue;
            }
            let body = s.event_body(&ev.event_id)?.map(|(_, b)| b);
            self.notify(UpdateKind::Missed, ev, body.as_ref());
        }
        self.tell_extensions_missed(&missed);
        Ok(())
    }

    /// Stores an event; an own message takes the place of its queued copy. The stream may bring
    /// it before the server's answer to the sending, then the copy is found by its content.
    fn store_event(&self, ev: &RoomEvent, d: &Decoded) -> CoreResult<bool> {
        let s = &self.inner.store;
        let mut delivered = self.delivered();
        if !s.insert_event(ev, d.body.as_ref(), d.session.as_deref())? {
            return Ok(false);
        }
        if ev.kind != event_type::MESSAGE || ev.sender != self.inner.me {
            return Ok(true);
        }
        let txn = match delivered.remove(&ev.event_id) {
            Some(txn) => Some(txn),
            None => s
                .pending(Some(&ev.room_id))?
                .into_iter()
                .find(|p| {
                    !delivered.values().any(|t| *t == p.txn_id) && d.body.as_ref() == Some(&p.body)
                })
                .map(|p| p.txn_id),
        };
        if let Some(txn) = txn {
            s.remove_pending(&txn)?;
        }
        Ok(true)
    }

    fn delivered(&self) -> std::sync::MutexGuard<'_, std::collections::HashMap<String, String>> {
        self.inner
            .delivered
            .lock()
            .unwrap_or_else(|e| e.into_inner())
    }

    /// Notification about a new message: who (and where) and the text if already decrypted. In a
    /// muted room only about one that calls me.
    fn notify(&self, kind: UpdateKind, ev: &RoomEvent, body: Option<&Value>) {
        let silent = body.is_some_and(is_silent);
        if silent || self.do_not_disturb() {
            return;
        }
        let sender = self.display_name(&ev.sender);
        let room = self.inner.store.room(&ev.room_id).ok().flatten();
        let mention = match self.inner.store.mention(&ev.event_id).ok().flatten() {
            Some(by_name)
                if !room
                    .as_ref()
                    .is_some_and(|r| self.mentions_quiet(r, !by_name)) =>
            {
                Some(if by_name {
                    MentionKind::Me
                } else {
                    MentionKind::Group
                })
            }
            _ => None,
        };
        let muted = self.room_muted(&ev.room_id);
        if muted && mention.is_none() {
            return;
        }
        let title = match room.and_then(|r| r.name) {
            Some(group) => format!("{sender} · {group}"),
            None => sender,
        };
        let text = body.and_then(message_text).filter(|t| !t.is_empty());
        self.emit(ClientUpdate {
            kind,
            users: vec![ev.sender.clone()],
            picture: body.and_then(open_picture),
            mention,
            muted,
            ..ClientUpdate::message(&ev.room_id, title, text)
        });
    }

    /// Effect of an event on other events and on the room.
    fn apply_effects(&self, ev: &RoomEvent, body: Option<&Value>) -> CoreResult<()> {
        let s = &self.inner.store;
        let target = str_field(&ev.content, "target");
        match ev.kind.as_str() {
            event_type::MESSAGE => {
                if let Some(b) = body {
                    self.sort_out_report(&ev.room_id, &ev.event_id, &ev.sender, b)?;
                    self.sort_out_mention(ev, b)?;
                }
            }
            event_type::EDIT => {
                if let (Some(t), Some(b)) = (target, body)
                    && str_field(b, "type") == Some(event_type::MESSAGE)
                    && let Some((sender, old)) = s.event_body(t)?
                    && sender == ev.sender
                {
                    s.apply_edit(t, &edited(old, b))?;
                }
            }
            event_type::REDACT => {
                if let Some(t) = target {
                    let old = s.event_body(t)?;
                    if let Some((_, b)) = &old {
                        self.p2p_forget(b);
                    }
                    s.apply_redact(t)?;
                    // Removing a reaction is a deletion too, the messages stay in place.
                    let reaction = old
                        .is_some_and(|(_, b)| str_field(&b, "type") == Some(event_type::REACTION));
                    if !reaction {
                        self.message_deleted(&ev.room_id, t);
                    }
                }
            }
            event_type::REACTION => {
                if let (Some(t), Some(k)) = (target, str_field(&ev.content, "key")) {
                    s.add_reaction(&ev.event_id, &ev.room_id, t, &ev.sender, k)?;
                }
            }
            event_type::PIN => self.emit(ClientUpdate::pins(&ev.room_id)),
            event_type::PROPOSAL => self.emit(ClientUpdate {
                room_id: Some(ev.room_id.clone()),
                ..ClientUpdate::of(UpdateKind::Proposals)
            }),
            event_type::MEMBER => {
                let m = str_field(&ev.content, "membership");
                if matches!(m, Some("leave" | "kick")) {
                    // A person who left must not read new messages.
                    self.inner.crypto.forget_outbound(&ev.room_id)?;
                }
                self.refresh_members_soon(&ev.room_id);
            }
            _ => {}
        }
        Ok(())
    }

    /// The key came after the message. A muted room told nothing about it, and only now it is seen
    /// that it calls me.
    fn notify_late(&self, ev: &RoomEvent, body: &Value) -> CoreResult<()> {
        let s = &self.inner.store;
        let fresh = now_ms() - ev.origin_ts < LATE_KEY;
        if fresh
            && self.room_muted(&ev.room_id)
            && s.mention(&ev.event_id)?.is_some()
            && s.room(&ev.room_id)?.is_some_and(|r| ev.seq > r.read_seq)
        {
            self.notify(UpdateKind::Message, ev, Some(body));
        }
        Ok(())
    }

    /// Session keys arrived: decrypt the events waiting for them.
    pub(super) fn retry_decrypt(&self, sessions: &[String]) -> CoreResult<()> {
        let s = &self.inner.store;
        let mut rooms = Vec::new();
        for sid in sessions {
            for w in s.waiting_for(sid)? {
                let d = self.decode(&w.event);
                if let Some(body) = d.body {
                    s.set_body(&w.event.event_id, &body)?;
                    self.apply_effects(&w.event, Some(&body))?;
                    self.notify_late(&w.event, &body)?;
                    self.tell_extensions_decrypted(&w.event, &body);
                    if !rooms.contains(&w.event.room_id) {
                        rooms.push(w.event.room_id.clone());
                    }
                }
            }
        }
        for room_id in rooms {
            self.emit(ClientUpdate::timeline(&room_id));
        }
        if !sessions.is_empty() {
            self.emit(ClientUpdate::of(UpdateKind::Rooms));
        }
        Ok(())
    }

    /// Loads fresh events missed without a connection (the stream is kept for 30 days).
    pub(super) async fn fill_gap(&self, room_id: &str, local_max: i64) -> CoreResult<()> {
        let mut before: Option<i64> = None;
        for _ in 0..10 {
            let page = self.fetch_page(room_id, before).await?;
            let reached = page.events.iter().any(|e| e.seq <= local_max + 1);
            for ev in &page.events {
                self.ingest(ev, false).await?;
            }
            if reached || page.next_before.is_none() {
                return Ok(());
            }
            before = page.next_before;
        }
        Ok(())
    }

    /// Loads fresh events of a chat not opened here yet.
    pub(super) async fn fetch_latest(&self, room_id: &str) -> CoreResult<()> {
        for ev in &self.fetch_page(room_id, None).await?.events {
            self.ingest(ev, false).await?;
        }
        Ok(())
    }

    async fn fetch_page(&self, room_id: &str, before: Option<i64>) -> CoreResult<EventsPage> {
        let mut q = vec![("limit", PAGE.to_string())];
        if let Some(b) = before {
            q.push(("before", b.to_string()));
        }
        self.inner.api.get(&["rooms", room_id, "events"], &q).await
    }

    /// Loads the page of history before the oldest saved event. `false`: there is nothing earlier.
    pub(super) async fn load_older(&self, room_id: &str) -> CoreResult<bool> {
        let s = &self.inner.store;
        if s.kv_get(&start_key(room_id))?.is_some() || s.is_archived(room_id) {
            return Ok(false);
        }
        let oldest = s.seq_range(room_id)?.map(|(min, _)| min);
        let page = self.fetch_page(room_id, oldest).await?;
        for ev in &page.events {
            self.ingest(ev, false).await?;
        }
        if page.next_before.is_none() {
            s.kv_set(&start_key(room_id), b"1")?;
        }
        Ok(!page.events.is_empty())
    }

    /// A timeline page up to `before` (exclusive); without `before`, the latest events and unsent
    /// ones. What is missing is loaded from the server.
    ///
    /// Messages written before I came are not shown while they are closed. A page with nothing to
    /// show is skipped; after several of them in a row there is nothing more to read.
    pub async fn timeline(&self, room_id: &str, before: Option<i64>) -> CoreResult<TimelinePage> {
        let mut page = self.timeline_part(room_id, before).await?;
        for _ in 0..CLOSED_PAGES {
            let Some(oldest) = page.oldest.filter(|_| page.seen == 0 && page.has_more) else {
                break;
            };
            let next = self.timeline_part(room_id, Some(oldest)).await?;
            page = Part {
                items: [next.items, page.items].concat(),
                closed: page.closed || next.closed,
                ..next
            };
        }
        Ok(TimelinePage {
            // The next page is read from the oldest message shown.
            has_more: page.has_more && page.seen > 0,
            closed: page.closed && self.history_is_open(room_id),
            items: page.items,
        })
    }

    async fn timeline_part(&self, room_id: &str, before: Option<i64>) -> CoreResult<Part> {
        let s = &self.inner.store;
        let hidden = self.hidden_messages();
        let limit = PAGE + hidden.len() as u32;
        let cached = s.timeline(room_id, before, limit)?.len() as u32;
        let mut at_start = s.kv_get(&start_key(room_id))?.is_some() || s.is_archived(room_id);
        if cached < limit && !at_start {
            let loaded = self.load_older(room_id).await;
            // Without the server the latest messages are still shown: what has just come must not
            // wait for the history.
            if before.is_some() || cached == 0 {
                loaded?;
            }
            at_start = s.kv_get(&start_key(room_id))?.is_some();
        }
        let (rows, queued) = {
            let _swap = self.delivered();
            let queued = match before {
                None => s.pending(Some(room_id))?,
                Some(_) => Vec::new(),
            };
            (s.timeline(room_id, before, limit)?, queued)
        };
        let senders: Vec<String> = rows.iter().map(|r| r.sender.clone()).collect();
        self.fetch_missing_profiles(senders);
        let others_read = s.room(room_id)?.map_or(0, |r| r.others_read_seq);
        // Channel events (place in the list) are not shown in the timeline.
        let stays = self.stays_of(room_id, &self.inner.me)?;
        let mut closed = false;
        let mut items: Vec<TimelineItem> = rows
            .iter()
            .filter(|r| r.kind != event_type::CHANNEL && !hidden.contains(&r.event_id))
            .filter(|r| {
                let is = Self::is_closed(&stays, &r.kind, r.body.as_ref(), r.seq);
                closed |= is;
                !is
            })
            .map(|r| {
                let mut item = self.item(r);
                item.read = item.mine && item.seq <= others_read;
                item
            })
            .collect();
        let seen = items.len();
        items.extend(queued.iter().map(|p| self.pending_item(p)));
        Ok(Part {
            has_more: rows.len() as u32 == limit || !at_start,
            oldest: rows.first().map(|r| r.seq),
            seen,
            closed,
            items,
        })
    }

    fn reply_preview(&self, event_id: &str, quote: Option<&str>) -> ReplyPreview {
        let found = self.inner.store.event_body(event_id).ok().flatten();
        let quote = quote.filter(|q| !q.trim().is_empty());
        let deleted = found.is_none() && self.inner.store.is_deleted(event_id).unwrap_or(false);
        ReplyPreview {
            event_id: event_id.to_owned(),
            deleted,
            earlier: found.is_none() && !deleted && self.is_earlier(event_id),
            sender_name: found
                .as_ref()
                .map(|(s, _)| self.display_name(s))
                .unwrap_or_default(),
            quoted: quote.is_some(),
            disappearing: found.as_ref().is_some_and(|(_, b)| is_disappearing(b)),
            text: match quote {
                Some(q) => Some(q.to_owned()),
                None => found.and_then(|(_, b)| message_text(&b)),
            },
        }
    }

    fn base_item(&self, id: &str, seq: i64, sender: &str, ts: i64, kind: ItemKind) -> TimelineItem {
        TimelineItem {
            id: id.to_owned(),
            seq,
            sender: sender.to_owned(),
            sender_name: self.display_name(sender),
            mine: sender == self.inner.me,
            ts,
            kind,
            text: String::new(),
            spans: Vec::new(),
            reply: None,
            forwarded: None,
            attachments: Vec::new(),
            edited: false,
            reactions: Vec::new(),
            state: SendState::Sent,
            member_user: None,
            member_name: None,
            membership: None,
            read: false,
            ttl: None,
            expires_at: None,
            silent: false,
            sticker: None,
            youtube: Vec::new(),
            space_invite: None,
            p2p: None,
            spoiler: false,
            call: None,
            via: None,
            mentions_me: self.inner.store.mention(id).ok().flatten().is_some(),
        }
    }

    fn fill_message(&self, item: &mut TimelineItem, body: &Value) {
        let c = body.get("content").cloned().unwrap_or(Value::Null);
        item.text = str_field(&c, "body").unwrap_or_default().to_owned();
        item.spans = if str_field(&c, "format") == Some(markup::FORMAT_MARKUP) {
            markup::parse(&item.text)
        } else if item.text.is_empty() {
            Vec::new()
        } else {
            vec![MarkupSpan {
                text: item.text.clone(),
                ..MarkupSpan::default()
            }]
        };
        item.spans = mentions::mark(
            std::mem::take(&mut item.spans),
            &mentions::mentions_of(&c),
            &self.inner.me,
            item.mentions_me,
        );
        item.reply =
            str_field(&c, "reply_to").map(|r| self.reply_preview(r, str_field(&c, "quote")));
        item.forwarded = c.get("forwarded").and_then(|f| {
            let from = str_field(f, "from")?.to_owned();
            Some(Forwarded {
                from_name: if from.is_empty() {
                    String::new()
                } else {
                    self.display_name(&from)
                },
                ts: f.get("ts").and_then(Value::as_i64).unwrap_or_default(),
                from,
            })
        });
        item.attachments = attachments_of(&c).collect();
        item.spoiler = c.get("spoiler").and_then(Value::as_bool) == Some(true);
        item.p2p = super::p2p::p2p_file(&c);
        item.ttl = ttl_of(&c);
        item.silent = is_silent(body);
        item.via = str_field(&c, "ext").map(|n| n.chars().take(40).collect());
        item.sticker = self.sticker_info(&c);
        item.youtube = super::links::youtube_ids(&item.text);
        item.space_invite = super::links::space_invite(&item.text);
    }

    pub(super) fn item(&self, r: &TimelineRow) -> TimelineItem {
        let mut item = self.base_item(
            &r.event_id,
            r.seq,
            &r.sender,
            r.origin_ts,
            ItemKind::Unsupported,
        );
        item.edited = r.edited;
        item.reactions = self.group_reactions(&r.reactions);
        if r.redacted {
            item.kind = ItemKind::Redacted;
            return item;
        }
        let body = r.body.as_ref();
        let inner_type = body.and_then(|b| str_field(b, "type"));
        item.kind = match (r.kind.as_str(), inner_type) {
            (event_type::MESSAGE, None) => ItemKind::Waiting,
            (event_type::MESSAGE, Some(UNDECRYPTABLE)) => ItemKind::Undecryptable,
            (event_type::MESSAGE, Some(event_type::MESSAGE)) => {
                if let Some(b) = body {
                    self.fill_message(&mut item, b);
                }
                // The server sees the lifetime in an open field, and that one counts.
                item.ttl = ttl_of(&r.raw.content).or(item.ttl);
                if item.ttl.is_some() {
                    item.expires_at = self.expiry_of(&r.event_id);
                }
                ItemKind::Message
            }
            (event_type::MEMBER, _) => {
                let c = &r.raw.content;
                let user = str_field(c, "user").unwrap_or_default();
                item.member_name = Some(self.display_name(user));
                item.member_user = Some(user.to_owned());
                item.membership = str_field(c, "membership").map(str::to_owned);
                ItemKind::Member
            }
            (event_type::ROOM_NAME, _) => {
                item.text = str_field(&r.raw.content, "name")
                    .unwrap_or_default()
                    .to_owned();
                ItemKind::RoomName
            }
            (event_type::ROOM_AVATAR, _) => ItemKind::RoomAvatar,
            (event_type::CALL_LOG, _) => {
                match serde_json::from_value::<CallLog>(r.raw.content.clone()) {
                    Ok(log) => {
                        item.call = Some(CallLogItem {
                            by_name: self.display_name(&log.by),
                            duration: log.duration,
                            missed: log.missed(),
                            mine: log.by == self.inner.me,
                            attended: log.users.contains(&self.inner.me),
                            by: log.by,
                        });
                        ItemKind::Call
                    }
                    Err(_) => ItemKind::Unsupported,
                }
            }
            _ => ItemKind::Unsupported,
        };
        item
    }

    /// An event from the server to show outside the timeline: from the database (with edits and
    /// reactions) or, if it is not there, decrypted on the spot.
    pub(super) fn item_of_event(&self, ev: &RoomEvent) -> CoreResult<TimelineItem> {
        if let Some(row) = self.inner.store.event_row(&ev.event_id)? {
            return Ok(self.item(&row));
        }
        Ok(self.item(&TimelineRow {
            event_id: ev.event_id.clone(),
            seq: ev.seq,
            sender: ev.sender.clone(),
            kind: ev.kind.clone(),
            origin_ts: ev.origin_ts,
            raw: ev.clone(),
            body: self.decode(ev).body,
            redacted: ev.redacted,
            edited: false,
            reactions: Vec::new(),
        }))
    }

    fn pending_item(&self, p: &PendingRow) -> TimelineItem {
        let me = self.inner.me.clone();
        let mut item = self.base_item(&p.txn_id, i64::MAX, &me, p.created_at, ItemKind::Message);
        self.fill_message(&mut item, &p.body);
        item.state = if p.failed {
            SendState::Failed
        } else {
            SendState::Sending
        };
        item
    }

    fn group_reactions(&self, list: &[(String, String)]) -> Vec<ReactionGroup> {
        let mut groups: BTreeMap<&str, (Vec<&str>, usize)> = BTreeMap::new();
        for (i, (key, sender)) in list.iter().enumerate() {
            let g = groups.entry(key.as_str()).or_insert((Vec::new(), i));
            g.0.push(sender);
        }
        let mut out: Vec<(usize, ReactionGroup)> = groups
            .into_iter()
            .map(|(key, (senders, first))| {
                (
                    first,
                    ReactionGroup {
                        key: key.to_owned(),
                        count: u32::try_from(senders.len()).unwrap_or(u32::MAX),
                        mine: senders.contains(&self.inner.me.as_str()),
                        users: senders
                            .iter()
                            .take(3)
                            .map(|a| ReactionUser {
                                address: (*a).to_owned(),
                                name: self.display_name(a),
                            })
                            .collect(),
                    },
                )
            })
            .collect();
        out.sort_by_key(|(first, _)| *first);
        out.into_iter().map(|(_, g)| g).collect()
    }

    // --- sending ----------------------------------------------------------

    /// Puts a message in the queue and sends it. Returns `txn_id`.
    pub fn send_message(
        &self,
        room_id: &str,
        text: &str,
        reply_to: Option<String>,
        quote: Option<String>,
        attachments: Vec<Attachment>,
        options: SendOptions,
    ) -> CoreResult<String> {
        let content =
            self.message_content(room_id, text, reply_to, quote, &attachments, &options)?;
        self.queue_message(room_id, content)
    }

    /// Content of a new message. Disappearing ones only in a direct chat.
    pub(super) fn message_content(
        &self,
        room_id: &str,
        text: &str,
        reply_to: Option<String>,
        quote: Option<String>,
        attachments: &[Attachment],
        options: &SendOptions,
    ) -> CoreResult<Value> {
        let mut content = text_content(text);
        self.add_mentions(room_id, &mut content)?;
        if let Some(r) = reply_to {
            content["reply_to"] = json!(r);
            if let Some(q) = quote.filter(|q| !q.trim().is_empty()) {
                content["quote"] = json!(q.chars().take(QUOTE_MAX).collect::<String>());
            }
        }
        if !attachments.is_empty() {
            content["attachments"] =
                Value::Array(attachments.iter().map(attachment_json).collect());
        }
        if options.spoiler && !attachments.is_empty() {
            content["spoiler"] = json!(true);
        }
        if options.silent {
            content["silent"] = json!(true);
        }
        if let Some(ttl) = options.ttl {
            let dm = self
                .inner
                .store
                .room(room_id)?
                .is_some_and(|r| r.kind == super::RoomKind::Dm);
            if !dm || !(1..=DISAPPEAR_MAX_SECS).contains(&ttl) {
                return Err(CoreError::api(
                    ErrorCode::BadRequest,
                    "disappearing messages work only in direct chats, up to 23:59:59",
                ));
            }
            content["ttl"] = json!(ttl);
        }
        Ok(content)
    }

    pub(super) fn queue_message(&self, room_id: &str, content: Value) -> CoreResult<String> {
        let txn = random_id();
        let body = json!({ "type": event_type::MESSAGE, "content": content });
        self.inner
            .store
            .add_pending(&txn, room_id, &body, now_ms())?;
        self.emit(ClientUpdate::timeline(room_id));
        self.send_queued(room_id);
        Ok(txn)
    }

    /// Forward messages to a room in order. Text, markup and files go as they are, `forwarded` is
    /// the author and time of the original (of the first one if forwarded again). Deleted and
    /// undecrypted ones are skipped. `hide_author`: without the author's name, "Forwarded message".
    pub fn forward_messages(
        &self,
        room_id: &str,
        event_ids: Vec<String>,
        hide_author: bool,
    ) -> CoreResult<u32> {
        let mut sent = 0;
        for id in event_ids {
            let Some((sender, ts, body)) = self.inner.store.event_for_forward(&id)? else {
                continue;
            };
            // Disappearing messages and direct files are not forwarded.
            if str_field(&body, "type") != Some(event_type::MESSAGE)
                || !super::p2p::is_forwardable(&body)
            {
                continue;
            }
            let c = body.get("content").cloned().unwrap_or(Value::Null);
            let mut content = json!({ "body": str_field(&c, "body").unwrap_or_default() });
            for key in ["format", "attachments", "sticker", "spoiler"] {
                if let Some(v) = c.get(key) {
                    content[key] = v.clone();
                }
            }
            content["forwarded"] = match c.get("forwarded") {
                _ if hide_author => json!({ "from": "", "ts": ts }),
                Some(f) if str_field(f, "from") == Some("") => f.clone(),
                Some(f) if str_field(f, "from").is_some() => f.clone(),
                _ => json!({ "from": sender, "ts": ts }),
            };
            self.queue_message(room_id, content)?;
            sent += 1;
        }
        Ok(sent)
    }

    /// Retry an unsent one.
    pub fn retry_send(&self, txn_id: &str) -> CoreResult<()> {
        let s = &self.inner.store;
        s.set_pending_failed(txn_id, false)?;
        if let Some(p) = s.pending(None)?.iter().find(|p| p.txn_id == txn_id) {
            self.send_queued(&p.room_id);
        }
        Ok(())
    }

    /// Remove an unsent one.
    pub fn discard_pending(&self, txn_id: &str) -> CoreResult<()> {
        let room = self
            .inner
            .store
            .pending(None)?
            .into_iter()
            .find(|p| p.txn_id == txn_id);
        self.inner.store.remove_pending(txn_id)?;
        if let Some(p) = room {
            self.emit(ClientUpdate::timeline(&p.room_id));
        }
        Ok(())
    }

    /// Sends everything unsent (after connecting).
    pub(super) fn flush_pending(&self) {
        let s = &self.inner.store;
        let Ok(list) = s.pending(None) else {
            return;
        };
        {
            // Accepted, but the stream has not brought them: sent again, the server knows them by
            // `txn_id` and answers with the same event.
            let mut delivered = self.delivered();
            delivered.retain(|_, txn| !list.iter().any(|p| p.txn_id == *txn));
        }
        let mut rooms = BTreeSet::new();
        for p in list {
            let _ = s.set_pending_failed(&p.txn_id, false);
            rooms.insert(p.room_id);
        }
        for room_id in rooms {
            self.send_queued(&room_id);
        }
    }

    /// Sends the queue of a room, strictly one after another: messages written in a row arrive in
    /// the same order.
    fn send_queued(&self, room_id: &str) {
        let me = self.clone();
        let room_id = room_id.to_owned();
        super::runtime().spawn(async move {
            let turn = me
                .inner
                .sending
                .lock()
                .unwrap_or_else(|e| e.into_inner())
                .entry(room_id.clone())
                .or_default()
                .clone();
            let _turn = turn.lock().await;
            while let Some(p) = me.next_queued(&room_id) {
                me.send_one(&p).await;
            }
        });
    }

    fn next_queued(&self, room_id: &str) -> Option<PendingRow> {
        let delivered = self.delivered();
        let list = self.inner.store.pending(Some(room_id)).ok()?;
        list.into_iter()
            .find(|p| !p.failed && !delivered.values().any(|txn| *txn == p.txn_id))
    }

    async fn send_one(&self, p: &PendingRow) {
        let result = self
            .send_encrypted(&p.room_id, &p.txn_id, event_type::MESSAGE, &p.body)
            .await;
        if let Err(e) = &result {
            crate::journal::add("Message", format!("not sent: {e}"));
        }
        let s = &self.inner.store;
        let done = match result {
            Ok(event_id) => {
                let mut delivered = self.delivered();
                if s.has_event(&event_id).unwrap_or(true) {
                    s.remove_pending(&p.txn_id)
                } else {
                    // Stays in the timeline until the stream brings the event.
                    delivered.insert(event_id, p.txn_id.clone());
                    return;
                }
            }
            // Many messages in a row: the queue goes on as soon as the server allows.
            Err(e) if e.api_code == Some(ErrorCode::RateLimited) => {
                tokio::time::sleep(SEND_PAUSE).await;
                return;
            }
            // Without a connection the rest would wait for the same answer one by one.
            Err(e) if e.kind == CoreErrorKind::Network => self.fail_queue(&p.room_id),
            Err(_) => s.set_pending_failed(&p.txn_id, true),
        };
        if done.is_err() {
            // The database is unavailable: the row would be taken again and again.
            self.delivered()
                .insert(format!("unsaved:{}", p.txn_id), p.txn_id.clone());
        }
        self.emit(ClientUpdate::timeline(&p.room_id));
    }

    fn fail_queue(&self, room_id: &str) -> CoreResult<()> {
        while let Some(p) = self.next_queued(room_id) {
            self.inner.store.set_pending_failed(&p.txn_id, true)?;
        }
        Ok(())
    }

    pub(super) async fn send_raw(
        &self,
        room_id: &str,
        txn_id: &str,
        kind: &str,
        content: Value,
    ) -> CoreResult<String> {
        let r: SendEventResponse = self
            .inner
            .api
            .send(
                Method::PUT,
                &["rooms", room_id, "send", txn_id],
                &SendEventRequest {
                    kind: kind.to_owned(),
                    content,
                },
            )
            .await?;
        Ok(r.event_id)
    }

    /// Encrypts an event. The lifetime of a disappearing message is repeated openly: the server
    /// erases the message by it (spec 03 §3.4.2).
    pub(super) async fn encrypt_for(&self, room_id: &str, inner: &Value) -> CoreResult<Value> {
        let members = self.active_members(room_id).await?;
        let mut enc = self
            .inner
            .crypto
            .encrypt_room(room_id, &members, inner)
            .await?;
        if let Some(ttl) = inner.get("content").and_then(ttl_of) {
            enc["ttl"] = json!(ttl);
        }
        Ok(enc)
    }

    async fn send_encrypted(
        &self,
        room_id: &str,
        txn_id: &str,
        kind: &str,
        inner: &Value,
    ) -> CoreResult<String> {
        let enc = self.encrypt_for(room_id, inner).await?;
        let id = self.send_raw(room_id, txn_id, kind, enc).await?;
        // A new outgoing session: its key is needed in the backup for other devices too.
        self.backup_soon();
        Ok(id)
    }

    /// Edit an own message.
    pub async fn edit_message(&self, room_id: &str, target: &str, text: &str) -> CoreResult<()> {
        let mut content = text_content(text);
        self.add_mentions(room_id, &mut content)?;
        let inner = json!({ "type": event_type::MESSAGE, "content": content });
        let enc = self.encrypt_for(room_id, &inner).await?;
        self.send_raw(
            room_id,
            &random_id(),
            event_type::EDIT,
            json!({ "target": target, "new_content": enc }),
        )
        .await
        .map(|_| ())
    }

    /// Delete a message (an own one; in a group an admin can delete any).
    pub async fn delete_message(&self, room_id: &str, target: &str) -> CoreResult<()> {
        self.send_raw(
            room_id,
            &random_id(),
            event_type::REDACT,
            json!({ "target": target }),
        )
        .await
        .map(|_| ())
    }

    /// Add or remove an own reaction.
    pub async fn toggle_reaction(&self, room_id: &str, target: &str, key: &str) -> CoreResult<()> {
        match self.inner.store.own_reaction(target, &self.inner.me, key)? {
            Some(reaction) => self.delete_message(room_id, &reaction).await,
            None => self
                .send_raw(
                    room_id,
                    &random_id(),
                    event_type::REACTION,
                    json!({ "target": target, "key": key }),
                )
                .await
                .map(|_| ()),
        }
    }

    /// Mark as read up to an event.
    pub async fn mark_read(&self, room_id: &str, event_id: &str) -> CoreResult<()> {
        if self.inner.store.is_archived(room_id) {
            return Ok(());
        }
        if self.chat_prefs().unread.iter().any(|r| r == room_id) {
            self.set_marked_unread(room_id, false).await?;
        }
        self.inner
            .api
            .call(
                Method::POST,
                &["rooms", room_id, "read"],
                Some(&ReadRequest {
                    event_id: event_id.to_owned(),
                }),
            )
            .await
    }
}

/// The longest quote (characters), spec 03 §3.4.1.
const QUOTE_MAX: usize = 1024;

/// `{body}` and `format: "markup"` if the text has markup.
pub(super) fn text_content(text: &str) -> Value {
    let mut c = json!({ "body": text });
    if markup::has_markup(text) {
        c["format"] = json!(markup::FORMAT_MARKUP);
    }
    c
}

/// Text of a decrypted message `{type: message, content: {body}}` for previews and notifications:
/// without markup markers, spoilers hidden.
pub(super) fn message_text(body: &Value) -> Option<String> {
    if str_field(body, "type") != Some(event_type::MESSAGE) || is_disappearing(body) {
        return None;
    }
    let c = body.get("content")?;
    if let Some((_, _, emoji)) = super::stickers::sticker_of(c) {
        return emoji;
    }
    let text = str_field(c, "body")?;
    if let Some(i) = super::links::space_invite(text).filter(|i| i.alone) {
        return Some(format!("✉️ {}", i.name));
    }
    Some(if str_field(c, "format") == Some(markup::FORMAT_MARKUP) {
        markup::plain(text)
    } else {
        text.to_owned()
    })
}

fn attachments_of(content: &Value) -> impl Iterator<Item = Attachment> {
    let list = content.get("attachments").and_then(Value::as_array);
    list.into_iter().flatten().filter_map(parse_attachment)
}

/// The first picture of a message for its notification; not under a spoiler and not in a
/// disappearing message.
fn open_picture(body: &Value) -> Option<Attachment> {
    let content = body.get("content")?;
    let covered = content.get("spoiler").and_then(Value::as_bool) == Some(true);
    if str_field(body, "type") != Some(event_type::MESSAGE) || covered || is_disappearing(body) {
        return None;
    }
    attachments_of(content).find(|a| a.mime.starts_with("image/"))
}

/// Lifetime of a disappearing message from its content.
pub(super) fn ttl_of(content: &Value) -> Option<u32> {
    content
        .get("ttl")
        .and_then(Value::as_u64)
        .and_then(|t| u32::try_from(t).ok())
        .filter(|t| (1..=DISAPPEAR_MAX_SECS).contains(t))
}

/// The decrypted message is a disappearing one (its text is not shown in previews).
pub(super) fn is_disappearing(body: &Value) -> bool {
    body.get("content").and_then(ttl_of).is_some()
}

fn is_silent(body: &Value) -> bool {
    body.get("content")
        .and_then(|c| c.get("silent"))
        .and_then(Value::as_bool)
        .unwrap_or(false)
}

pub(super) fn is_sticker(body: &Value) -> bool {
    body.get("content")
        .and_then(super::stickers::sticker_of)
        .is_some()
}

/// An edit changes only the text: files, reply and the rest stay.
fn edited(mut old: Value, new: &Value) -> Value {
    if let (Some(o), Some(n)) = (
        old.get_mut("content").and_then(Value::as_object_mut),
        new.get("content").and_then(Value::as_object),
    ) {
        for key in ["body", "format", "mentions"] {
            match n.get(key) {
                Some(v) => o.insert(key.to_owned(), v.clone()),
                None => o.remove(key),
            };
        }
    }
    old
}

pub(super) fn has_attachments(body: &Value) -> bool {
    if body
        .get("content")
        .and_then(super::p2p::parse_p2p)
        .is_some()
    {
        return true;
    }
    body.get("content")
        .and_then(|c| c.get("attachments"))
        .and_then(Value::as_array)
        .is_some_and(|a| !a.is_empty())
}

pub(super) fn attachment_json(a: &Attachment) -> Value {
    json!({ "uri": a.uri, "name": a.name, "mime": a.mime, "size": a.size, "key": a.key, "sha256": a.sha256 })
}

pub(super) fn parse_attachment(v: &Value) -> Option<Attachment> {
    Some(Attachment {
        uri: str_field(v, "uri")?.to_owned(),
        name: str_field(v, "name").unwrap_or("file").to_owned(),
        mime: str_field(v, "mime")
            .unwrap_or("application/octet-stream")
            .to_owned(),
        size: v.get("size").and_then(Value::as_u64).unwrap_or(0),
        key: str_field(v, "key")?.to_owned(),
        sha256: str_field(v, "sha256")?.to_owned(),
    })
}

#[cfg(test)]
mod picture_tests {
    use super::open_picture;
    use serde_json::{Value, json};

    fn message(content: &Value) -> Value {
        json!({ "type": "message", "content": content })
    }

    fn file(mime: &str) -> Value {
        json!({ "uri": "u", "name": "n", "mime": mime, "size": 1, "key": "k", "sha256": mime })
    }

    #[test]
    fn a_notification_shows_the_first_open_picture() {
        let files = json!([file("text/plain"), file("image/png"), file("image/jpeg")]);
        let found = open_picture(&message(&json!({ "attachments": files })));
        assert_eq!(found.map(|a| a.mime).as_deref(), Some("image/png"));
        let covered = json!({ "attachments": files, "spoiler": true });
        assert!(open_picture(&message(&covered)).is_none());
        assert!(open_picture(&message(&json!({ "body": "hi" }))).is_none());
    }
}
