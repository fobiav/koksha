//! Reports about errors and suggestions (spec 03 §3.2.1): an ordinary encrypted message with the
//! field `report` in a direct chat with the person the server names, and the list of them for that
//! person.

use std::io::Write;
use std::path::Path;

use koksha_proto::account::MeResponse;
use koksha_proto::room::RoomKind;
use serde_json::{Value, json};

use super::timeline::{parse_attachment, str_field, text_content};
use super::{Client, ClientUpdate, MessageQuery, Report, ReportItem, ReportKind, UpdateKind};
use crate::error::{CoreError, CoreErrorKind, CoreResult, ErrorCode};

const JOURNAL: &str = "koksha-journal.txt";
/// Messages read from the database at once.
const BATCH: u32 = 200;
/// How many solved ones are remembered.
const SOLVED_MAX: usize = 1000;
/// Names of the version and the system come from the other person's app.
const NAME_MAX: usize = 100;

fn kind_name(kind: ReportKind) -> &'static str {
    match kind {
        ReportKind::Bug => "bug",
        ReportKind::Idea => "idea",
    }
}

fn report_json(r: &Report) -> Value {
    let mut v = json!({ "kind": kind_name(r.kind), "version": r.version, "system": r.system });
    if let Some(m) = r.minutes {
        v["minutes"] = json!(m);
    }
    v
}

fn parse_report(content: &Value) -> Option<Report> {
    let v = content.get("report")?;
    let name = |k| {
        str_field(v, k)
            .unwrap_or_default()
            .chars()
            .take(NAME_MAX)
            .collect()
    };
    Some(Report {
        kind: match str_field(v, "kind")? {
            "bug" => ReportKind::Bug,
            "idea" => ReportKind::Idea,
            _ => return None,
        },
        text: str_field(content, "body").unwrap_or_default().to_owned(),
        version: name("version"),
        system: name("system"),
        minutes: v
            .get("minutes")
            .and_then(Value::as_u64)
            .and_then(|m| u32::try_from(m).ok()),
    })
}

/// A report as a text file: what it is about, then the journal.
pub fn report_file(r: &Report, from: Option<&str>, journal: Option<&str>) -> String {
    let mut out = format!(
        "Koksha report: {}\nVersion: {}\nSystem: {}\n",
        kind_name(r.kind),
        r.version,
        r.system
    );
    if let Some(from) = from {
        out += &format!("From: {from}\n");
    }
    out += &format!("\n{}\n", r.text.trim());
    if let Some(j) = journal {
        match r.minutes {
            Some(m) => out += &format!("\nJournal of the last {m} min:\n{j}"),
            None => out += &format!("\nJournal:\n{j}"),
        }
    }
    out
}

fn io(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Io, e.to_string())
}

impl Client {
    /// Who gets reports on this server; `None`: nobody, a report can only be saved to a file.
    pub async fn reports_to(&self) -> CoreResult<Option<String>> {
        let me: MeResponse = self.inner.api.get(&["me"], &[]).await?;
        Ok(me.reports_to)
    }

    /// Sends a report to the person the server names (to "Saved messages" if this is me).
    pub async fn send_report(&self, report: &Report, journal: Option<String>) -> CoreResult<()> {
        let to = self
            .reports_to()
            .await?
            .ok_or_else(|| CoreError::api(ErrorCode::NotFound, "nobody gets reports here"))?;
        let room = if to == self.inner.me {
            self.saved_room().await?
        } else {
            self.open_dm(&to).await?
        };
        let mut content = text_content(report.text.trim());
        content["report"] = report_json(report);
        if let Some(j) = journal {
            let file = self.upload_bytes(JOURNAL.into(), j.into_bytes()).await?;
            content["attachments"] = json!([super::timeline::attachment_json(&file)]);
        }
        self.queue_message(&room, content)?;
        Ok(())
    }

    /// Reports I have got that are on this device, the newest first.
    pub fn reports(&self) -> CoreResult<Vec<ReportItem>> {
        let s = &self.inner.store;
        let hidden = self.hidden_messages();
        let solved = self.chat_prefs().reports_solved;
        let mut out = Vec::new();
        for room in s.rooms()? {
            let own = match room.kind {
                RoomKind::Dm => false,
                RoomKind::Saved => true,
                _ => continue,
            };
            let mut cursor = i64::MAX;
            loop {
                let rows =
                    s.messages_before(&room.room_id, cursor, &MessageQuery::default(), BATCH)?;
                let last = rows.len() < BATCH as usize;
                for row in rows {
                    cursor = row.seq;
                    let content = row.body.get("content").unwrap_or(&Value::Null);
                    let Some(report) = parse_report(content) else {
                        continue;
                    };
                    let Some(ev) = s.event(&row.event_id)? else {
                        continue;
                    };
                    if hidden.contains(&row.event_id) || (ev.sender == self.inner.me) != own {
                        continue;
                    }
                    out.push(ReportItem {
                        solved: solved.contains(&row.event_id),
                        id: row.event_id,
                        sender_name: self.display_name(&ev.sender),
                        sender: ev.sender,
                        ts: ev.origin_ts,
                        journal: content
                            .get("attachments")
                            .and_then(Value::as_array)
                            .and_then(|a| a.first())
                            .and_then(parse_attachment),
                        report,
                    });
                }
                if last {
                    break;
                }
            }
        }
        out.sort_by_key(|r| std::cmp::Reverse(r.ts));
        Ok(out)
    }

    /// Mark a report solved or not, on all own devices.
    pub async fn set_report_solved(&self, id: &str, on: bool) -> CoreResult<()> {
        self.update_prefs(|p| {
            p.reports_solved.retain(|r| r != id);
            if on {
                p.reports_solved.push(id.to_owned());
                let extra = p.reports_solved.len().saturating_sub(SOLVED_MAX);
                p.reports_solved.drain(..extra);
            }
        })
        .await?;
        self.emit(ClientUpdate::of(UpdateKind::ClientPrefs));
        Ok(())
    }

    /// The journal of a report, if it has one.
    pub async fn report_journal(&self, item: &ReportItem) -> CoreResult<Option<String>> {
        let Some(file) = &item.journal else {
            return Ok(None);
        };
        let bytes = self.download_bytes(file).await?;
        Ok(Some(String::from_utf8_lossy(&bytes).into_owned()))
    }

    /// Saves reports: one as a text file, several as an archive of such files.
    pub async fn export_reports(&self, items: Vec<ReportItem>, dest: &Path) -> CoreResult<()> {
        let mut files = Vec::new();
        for item in &items {
            // The file could have been deleted from the server, the description is still worth it.
            let journal = match self.report_journal(item).await {
                Ok(j) => j,
                Err(e) if e.api_code == Some(ErrorCode::NotFound) => None,
                Err(e) => return Err(e),
            };
            files.push(report_file(
                &item.report,
                Some(&item.sender_name),
                journal.as_deref(),
            ));
        }
        let data = match <[String; 1]>::try_from(files) {
            Ok([one]) => one.into_bytes(),
            Err(files) => archive(&items, &files).map_err(io)?,
        };
        super::files::write_file(dest, data).await
    }
}

fn archive(items: &[ReportItem], files: &[String]) -> zip::result::ZipResult<Vec<u8>> {
    let mut zip = zip::ZipWriter::new(std::io::Cursor::new(Vec::new()));
    let options = zip::write::SimpleFileOptions::default();
    for (i, (item, text)) in items.iter().zip(files).enumerate() {
        let name = format!("{:03}-{}.txt", i + 1, kind_name(item.report.kind));
        zip.start_file(name, options)?;
        zip.write_all(text.as_bytes())?;
    }
    Ok(zip.finish()?.into_inner())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_report_survives_the_message() {
        let r = Report {
            kind: ReportKind::Bug,
            text: "no sound".into(),
            version: "0.1.33".into(),
            system: "Windows 11".into(),
            minutes: Some(5),
        };
        let content = json!({ "body": "no sound", "report": report_json(&r) });
        assert_eq!(parse_report(&content), Some(r.clone()));
        assert_eq!(parse_report(&json!({ "body": "x" })), None);
        let odd = json!({ "body": "x", "report": { "kind": "other" } });
        assert_eq!(parse_report(&odd), None);
        let text = report_file(&r, None, Some("line\n"));
        assert!(text.contains("no sound") && text.ends_with("last 5 min:\nline\n"));
    }
}
