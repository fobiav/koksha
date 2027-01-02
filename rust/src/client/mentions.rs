//! Mentions: "@name" and calls to everybody (`@online`, `@here`, `@everyone`).
//!
//! The text says who is called as it is written, and the field `mentions` of the encrypted content
//! says who is meant. Whether it concerns me is decided once, when the message arrives, by my own
//! device: the sender cannot make a call I would not accept.

use koksha_proto::room::{Role, RoomEvent, RoomKind, RoomSummary};
use serde_json::{Value, json};

use super::markup::MarkupSpan;
use super::markup::SpanMention;
use super::timeline::str_field;
use super::types::{MentionGroup, MentionList, MentionPick, UserStatus};
use super::{Client, ClientUpdate, UpdateKind};
use crate::error::CoreResult;
use crate::store::now_ms;

/// Names and groups in one message.
const MAX: usize = 50;
/// A longer name in a message of somebody else is not a mention.
const TEXT_MAX: usize = 200;
/// `@online` is for those who are online at this moment: a later device has missed it.
const NOW: i64 = 2 * 60 * 1000;

const GROUPS: [(MentionGroup, &str); 3] = [
    (MentionGroup::Online, "online"),
    (MentionGroup::Here, "here"),
    (MentionGroup::Everyone, "everyone"),
];

#[derive(Debug, Clone, PartialEq, Eq)]
enum Whom {
    Person(String),
    Group(MentionGroup),
}

/// What is written in the text, with the "@", and who is meant.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(super) struct Mention {
    text: String,
    whom: Whom,
}

fn part_of_word(c: char) -> bool {
    c.is_alphanumeric() || c == '_'
}

/// The length of `name` at the beginning of `text` in any case, if the word ends there.
fn begins_with(text: &str, name: &str) -> Option<usize> {
    let mut chars = text.char_indices().peekable();
    for n in name.chars() {
        let (_, c) = chars.next()?;
        if c != n && !c.to_lowercase().eq(n.to_lowercase()) {
            return None;
        }
    }
    match chars.peek() {
        Some((_, c)) if part_of_word(*c) => None,
        Some((at, _)) => Some(*at),
        None => Some(text.len()),
    }
}

/// Every "@" that may begin a mention: not inside a word, as in an address.
fn starts(text: &str) -> impl Iterator<Item = usize> + '_ {
    text.match_indices('@')
        .map(|(at, _)| at)
        .filter(|at| !text[..*at].chars().next_back().is_some_and(part_of_word))
}

/// Whom the text calls: the longest of `names` at every "@". People of the same name are all called.
fn called(text: &str, names: &[(String, Whom)]) -> Vec<Mention> {
    let mut out: Vec<Mention> = Vec::new();
    for at in starts(text) {
        let rest = &text[at + 1..];
        let longest = names.iter().filter_map(|(n, _)| begins_with(rest, n)).max();
        let Some(len) = longest else { continue };
        for (name, whom) in names {
            let m = Mention {
                text: text[at..=at + len].to_owned(),
                whom: whom.clone(),
            };
            if begins_with(rest, name) == Some(len) && !out.contains(&m) && out.len() < MAX {
                out.push(m);
            }
        }
    }
    out
}

fn to_json(list: &[Mention]) -> Value {
    list.iter()
        .map(|m| match &m.whom {
            Whom::Person(user) => json!({ "text": m.text, "user": user }),
            Whom::Group(g) => {
                let name = GROUPS.iter().find(|(x, _)| x == g).map(|(_, n)| *n);
                json!({ "text": m.text, "group": name })
            }
        })
        .collect()
}

/// Mentions in the content of a message.
pub(super) fn mentions_of(content: &Value) -> Vec<Mention> {
    let list = content.get("mentions").and_then(Value::as_array);
    list.into_iter()
        .flatten()
        .take(MAX)
        .filter_map(|v| {
            let text = str_field(v, "text")
                .filter(|t| t.len() > 1 && t.len() <= TEXT_MAX && t.starts_with('@'))?;
            let whom = match (str_field(v, "user"), str_field(v, "group")) {
                (Some(user), _) => Whom::Person(user.to_owned()),
                (None, Some(name)) => {
                    Whom::Group(GROUPS.iter().find(|(_, n)| *n == name).map(|(g, _)| *g)?)
                }
                _ => return None,
            };
            Some(Mention {
                text: text.to_owned(),
                whom,
            })
        })
        .collect()
}

/// Cuts the mentions out of the pieces of a text. `mine`: the message calls me.
pub(super) fn mark(
    spans: Vec<MarkupSpan>,
    mentions: &[Mention],
    me: &str,
    mine: bool,
) -> Vec<MarkupSpan> {
    if mentions.is_empty() {
        return spans;
    }
    let mut out = Vec::with_capacity(spans.len());
    for span in spans {
        if span.code {
            out.push(span);
            continue;
        }
        let mut done = 0;
        let mut piece = |text: &str, mention: Option<SpanMention>| {
            if !text.is_empty() {
                out.push(MarkupSpan {
                    text: text.to_owned(),
                    mention,
                    ..span.clone()
                });
            }
        };
        for at in starts(&span.text) {
            let found = mentions
                .iter()
                .filter(|m| begins_with(&span.text[at..], &m.text).is_some())
                .max_by_key(|m| m.text.len());
            let Some(m) = found.filter(|_| at >= done) else {
                continue;
            };
            piece(&span.text[done..at], None);
            done = at + m.text.len();
            let all = || mentions.iter().filter(|x| x.text == m.text);
            let user = match &m.whom {
                // Of several people of one name it is me if I am among them.
                Whom::Person(_) if all().any(|x| x.whom == Whom::Person(me.to_owned())) => {
                    Some(me.to_owned())
                }
                Whom::Person(user) => Some(user.clone()),
                Whom::Group(_) => None,
            };
            piece(
                &span.text[at..done],
                Some(SpanMention {
                    me: user.as_deref().map_or(mine, |u| u == me),
                    user,
                }),
            );
        }
        piece(&span.text[done..], None);
    }
    out
}

/// Which calls to everybody a person with this role may make in the room.
fn groups_for(room: &RoomSummary, role: Role) -> Vec<MentionGroup> {
    match room.kind {
        RoomKind::Group => vec![MentionGroup::Online, MentionGroup::Everyone],
        RoomKind::Channel if role >= Role::Admin => {
            let private = room.channel.as_ref().is_some_and(|c| c.private);
            let all = (!private).then_some(MentionGroup::Everyone);
            [MentionGroup::Online, MentionGroup::Here]
                .into_iter()
                .chain(all)
                .collect()
        }
        _ => Vec::new(),
    }
}

impl Client {
    /// The name everybody knows: an alias is only mine and must not get into a message.
    fn public_name(&self, address: &str) -> String {
        self.cached_profile(address).map_or_else(
            || address.split('@').next().unwrap_or(address).to_owned(),
            |p| p.display_name,
        )
    }

    /// The members of a room, without me, and the names they are called by.
    fn called_by(&self, room_id: &str) -> CoreResult<Vec<(String, String)>> {
        let members = self.inner.store.members(room_id)?;
        Ok(members
            .into_iter()
            .flat_map(|s| s.members)
            .filter(|m| super::rooms::active(m.membership) && m.user != self.inner.me)
            .map(|m| (self.public_name(&m.user), m.user))
            .filter(|(name, _)| !name.is_empty())
            .collect())
    }

    fn my_role(&self, room: &RoomSummary) -> Role {
        let parent = room
            .channel
            .as_ref()
            .and_then(|c| self.inner.store.room(&c.parent).ok().flatten());
        parent.map_or(room.my_role, |p| p.my_role.max(room.my_role))
    }

    /// Whom I may mention in a room.
    pub async fn mention_list(&self, room_id: &str) -> CoreResult<MentionList> {
        let Some(room) = self.inner.store.room(room_id)? else {
            return Ok(MentionList::default());
        };
        if !matches!(room.kind, RoomKind::Group | RoomKind::Channel) {
            return Ok(MentionList::default());
        }
        if self.inner.store.members(room_id)?.is_none() {
            self.fetch_members(room_id).await?;
        }
        let names = self.called_by(room_id)?;
        let mut people: Vec<MentionPick> = names
            .iter()
            .map(|(name, address)| {
                // People of one name are told apart by the address.
                let alone = names.iter().filter(|(n, _)| n == name).count() == 1;
                let text = if alone { name } else { address };
                MentionPick {
                    address: address.clone(),
                    name: self.display_name(address),
                    text: format!("@{text}"),
                }
            })
            .collect();
        people.sort_by_key(|p| p.name.to_lowercase());
        Ok(MentionList {
            people,
            groups: groups_for(&room, self.my_role(&room)),
        })
    }

    /// Adds to the content of an own message whom its text calls.
    pub(super) fn add_mentions(&self, room_id: &str, content: &mut Value) -> CoreResult<()> {
        let text = str_field(content, "body").unwrap_or_default();
        if !text.contains('@') {
            return Ok(());
        }
        let Some(room) = self.inner.store.room(room_id)? else {
            return Ok(());
        };
        let mut names: Vec<(String, Whom)> = Vec::new();
        if matches!(room.kind, RoomKind::Group | RoomKind::Channel) {
            for (name, address) in self.called_by(room_id)? {
                names.push((name, Whom::Person(address.clone())));
                names.push((address.clone(), Whom::Person(address)));
            }
        }
        for g in groups_for(&room, self.my_role(&room)) {
            if let Some((_, name)) = GROUPS.iter().find(|(x, _)| *x == g) {
                names.push(((*name).to_owned(), Whom::Group(g)));
            }
        }
        let list = called(text, &names);
        if !list.is_empty() {
            content["mentions"] = to_json(&list);
        }
        Ok(())
    }

    /// Whether the sender may call everybody: in a group anyone, on a server its admins. While the
    /// members are not known the sender is believed.
    fn may_call(&self, room: &RoomSummary, sender: &str, group: MentionGroup) -> bool {
        let of = room.channel.as_ref().map_or(&room.room_id, |c| &c.parent);
        let role = match self.inner.store.members(of) {
            Ok(Some(state)) => state
                .members
                .iter()
                .find(|m| m.user == sender)
                .map_or(Role::Member, |m| m.role),
            _ => Role::Admin,
        };
        groups_for(room, role).contains(&group)
    }

    fn online_at(&self, ts: i64) -> bool {
        !self.away()
            && !self.idle()
            && self.privacy().status != UserStatus::Invisible
            && (now_ms() - ts).abs() < NOW
    }

    /// A message has come: remembers if it calls me.
    pub(super) fn sort_out_mention(&self, ev: &RoomEvent, body: &Value) -> CoreResult<()> {
        let s = &self.inner.store;
        let list = body.get("content").map(mentions_of).unwrap_or_default();
        if list.is_empty() || ev.sender == self.inner.me || s.mention(&ev.event_id)?.is_some() {
            return Ok(());
        }
        let Some(room) = s.room(&ev.room_id)? else {
            return Ok(());
        };
        let by_name = list
            .iter()
            .any(|m| matches!(&m.whom, Whom::Person(u) if *u == self.inner.me));
        let with_all = || {
            list.iter().any(|m| match &m.whom {
                Whom::Group(g) => {
                    (*g != MentionGroup::Online || self.online_at(ev.origin_ts))
                        && self.may_call(&room, &ev.sender, *g)
                }
                Whom::Person(_) => false,
            })
        };
        if !by_name && !with_all() {
            return Ok(());
        }
        s.add_mention(&ev.event_id, &ev.room_id, ev.seq, by_name)
    }

    /// Mentions of me in this room do not notify: by name, or with everybody (`group`).
    pub async fn set_mentions_quiet(
        &self,
        room_id: &str,
        group: bool,
        quiet: bool,
    ) -> CoreResult<()> {
        self.update_prefs(|p| {
            let list = if group {
                &mut p.group_mentions_quiet
            } else {
                &mut p.mentions_quiet
            };
            list.retain(|r| r != room_id);
            if quiet {
                list.push(room_id.to_owned());
            }
        })
        .await?;
        self.emit(ClientUpdate::of(UpdateKind::Rooms));
        Ok(())
    }

    /// The same for a room with its server.
    pub(super) fn mentions_quiet(&self, room: &RoomSummary, group: bool) -> bool {
        let prefs = self.chat_prefs();
        let list = if group {
            &prefs.group_mentions_quiet
        } else {
            &prefs.mentions_quiet
        };
        let parent = room.channel.as_ref().map(|c| &c.parent);
        list.iter().any(|r| *r == room.room_id || Some(r) == parent)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn person(name: &str, user: &str) -> (String, Whom) {
        (name.to_owned(), Whom::Person(user.to_owned()))
    }

    #[test]
    fn names_in_a_text() {
        let names = [
            person("Anna", "anna@x"),
            person("Anna Lee", "lee@x"),
            person("Оля", "olga@x"),
            ("everyone".to_owned(), Whom::Group(MentionGroup::Everyone)),
        ];
        let found = |text: &str| {
            called(text, &names)
                .into_iter()
                .map(|m| m.text)
                .collect::<Vec<_>>()
        };
        assert_eq!(found("@Anna, and @оля!"), ["@Anna", "@оля"]);
        assert_eq!(found("@anna lee: hi"), ["@anna lee"], "the longest name");
        assert_eq!(found("@Annabel mail@everyone @"), Vec::<String>::new());
        assert_eq!(found("(@everyone) @Anna @Anna"), ["@everyone", "@Anna"]);
        let twins = [person("Max", "a@x"), person("max", "b@x")];
        assert_eq!(called("@Max", &twins).len(), 2, "both are called");
    }

    #[test]
    fn mentions_survive_the_message_and_cut_its_text() {
        let list = called(
            "**@Anna** `@Anna` @online",
            &[
                person("Anna", "anna@x"),
                ("online".to_owned(), Whom::Group(MentionGroup::Online)),
            ],
        );
        let back = mentions_of(&json!({ "mentions": to_json(&list) }));
        assert_eq!(back, list);
        let spans = mark(
            super::super::markup::parse("**@Anna** `@Anna` @online"),
            &back,
            "anna@x",
            true,
        );
        let marked: Vec<_> = spans
            .iter()
            .filter_map(|s| s.mention.as_ref().map(|m| (s.text.as_str(), m.me)))
            .collect();
        assert_eq!(marked, [("@Anna", true), ("@online", true)]);
        assert!(spans[0].bold && spans.iter().any(|s| s.code && s.text == "@Anna"));
        let odd = json!({ "mentions": [{ "text": "Anna", "user": "a" }, { "text": "@x" }, 5] });
        assert_eq!(mentions_of(&odd), []);
    }
}
