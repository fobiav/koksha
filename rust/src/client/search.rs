//! Search in messages. The server sees only encrypted ones, so the search runs on the device. In
//! one chat, history that has not been here yet is loaded on the way; in all chats at once, what is
//! on the device is looked through.

use serde_json::Value;

use super::timeline::message_text;
use super::{Client, FoundMessage, FoundPage, MessageQuery, MessageSearchPage};
use crate::error::CoreResult;

/// Messages in one answer.
const PAGE: usize = 30;
/// Messages read from the database at once.
const BATCH: u32 = 200;
/// Steps in one call: what is found is shown before the whole history has been looked through.
const STEPS: usize = 10;
/// Clocks of different devices: an event may be stamped a little earlier than the one before it.
const CLOCK_SLACK_MS: i64 = 24 * 60 * 60 * 1000;

/// For comparison: case and `ё` do not matter.
fn folded(text: &str) -> String {
    text.to_lowercase().replace('ё', "е")
}

/// What a message is found by: its visible text and names of files. `None`: it is not searched
/// (disappearing).
fn searchable(body: &Value) -> Option<String> {
    let mut text = message_text(body)?;
    let content = body.get("content")?;
    let files = content
        .get("attachments")
        .and_then(Value::as_array)
        .into_iter()
        .flatten()
        .chain(content.get("p2p"));
    for name in files.filter_map(|f| f.get("name").and_then(Value::as_str)) {
        text.push('\n');
        text.push_str(name);
    }
    Some(folded(&text))
}

impl Client {
    /// Messages of a chat, the newest first: with all the words of `query.text`, from the given
    /// person, in the given time. `before`: `next_before` of the previous page.
    pub async fn search_messages(
        &self,
        room_id: &str,
        query: &MessageQuery,
        before: Option<i64>,
    ) -> CoreResult<MessageSearchPage> {
        let s = &self.inner.store;
        let text = folded(&query.text);
        let words: Vec<&str> = text.split_whitespace().collect();
        let hidden = self.hidden_messages();
        let mut cursor = before.unwrap_or(i64::MAX);
        let mut items = Vec::new();
        for _ in 0..STEPS {
            let rows = s.messages_before(room_id, cursor, query, BATCH)?;
            let more_here = rows.len() == BATCH as usize;
            for row in rows {
                cursor = row.seq;
                let found = !hidden.contains(&row.event_id)
                    && searchable(&row.body).is_some_and(|t| words.iter().all(|w| t.contains(w)));
                if found && let Some(row) = s.event_row(&row.event_id)? {
                    items.push(self.item(&row));
                }
                if items.len() == PAGE {
                    return Ok(MessageSearchPage {
                        items,
                        next_before: Some(cursor),
                    });
                }
            }
            if more_here {
                continue;
            }
            // Everything on the device has been looked through.
            let oldest = s.oldest_event(room_id)?;
            let early_enough = match (oldest, query.from) {
                (Some((_, ts)), Some(from)) => ts < from - CLOCK_SLACK_MS,
                _ => false,
            };
            if early_enough {
                return Ok(MessageSearchPage {
                    items,
                    next_before: None,
                });
            }
            if let Some((seq, _)) = oldest {
                cursor = cursor.min(seq);
            }
            match self.load_older(room_id).await {
                Ok(true) => {}
                Ok(false) => {
                    return Ok(MessageSearchPage {
                        items,
                        next_before: None,
                    });
                }
                // What is found already is better than an error; the next page will tell it.
                Err(_) if !items.is_empty() => break,
                Err(e) => return Err(e),
            }
        }
        Ok(MessageSearchPage {
            items,
            next_before: Some(cursor),
        })
    }

    /// Messages of all chats that are on the device, the newest first. `before`: `next_before` of
    /// the previous page.
    pub fn search_everywhere(
        &self,
        query: &MessageQuery,
        before: Option<i64>,
    ) -> CoreResult<FoundPage> {
        let s = &self.inner.store;
        let text = folded(&query.text);
        let words: Vec<&str> = text.split_whitespace().collect();
        let hidden = self.hidden_messages();
        let mut cursor = before.or(query.until).unwrap_or(i64::MAX);
        let mut items = Vec::new();
        for _ in 0..STEPS {
            let rows = s.messages_everywhere(cursor, query, BATCH)?;
            let last = rows.len() < BATCH as usize;
            for (room_id, ts, row) in rows {
                // Messages of one moment stay on one page.
                if items.len() >= PAGE && ts < cursor {
                    return Ok(FoundPage {
                        items,
                        next_before: Some(cursor),
                    });
                }
                cursor = ts;
                let found = !hidden.contains(&row.event_id)
                    && searchable(&row.body).is_some_and(|t| words.iter().all(|w| t.contains(w)));
                if found && let Some(row) = s.event_row(&row.event_id)? {
                    let item = self.item(&row);
                    items.push(FoundMessage { room_id, item });
                }
            }
            if last {
                return Ok(FoundPage {
                    items,
                    next_before: None,
                });
            }
        }
        Ok(FoundPage {
            items,
            next_before: Some(cursor),
        })
    }
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;

    #[test]
    fn text_and_file_names_are_searched_disappearing_are_not() {
        let body = |content: Value| json!({ "type": "message", "content": content });
        let plain = body(
            json!({ "body": "Ёлка СТОИТ", "attachments": [{ "name": "План.PDF" }], "p2p": { "name": "Movie.mkv" } }),
        );
        let text = searchable(&plain).expect("searched");
        for word in ["елка", "стоит", "план.pdf", "movie"] {
            assert!(text.contains(word), "{word} in {text}");
        }
        assert_eq!(searchable(&body(json!({ "body": "x", "ttl": 5 }))), None);
    }
}
