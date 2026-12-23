//! Links in message text: YouTube clips for cards (spec 03 §3.4.3).

/// How many YouTube cards to show for one message.
const YOUTUBE_MAX: usize = 3;

/// Clip ids from links `youtube.com/watch?v=`, `youtu.be/`, `/shorts/`, `/embed/`, `/live/` (with
/// `www.`, `m.`, `music.` and without a scheme), without repeats.
pub fn youtube_ids(text: &str) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for word in text
        .split(|c: char| c.is_whitespace() || matches!(c, '<' | '>' | '(' | ')' | '"' | '|' | '*'))
    {
        if let Some(id) = youtube_id(word)
            && !out.contains(&id)
        {
            out.push(id);
            if out.len() == YOUTUBE_MAX {
                break;
            }
        }
    }
    out
}

fn youtube_id(word: &str) -> Option<String> {
    let rest = word
        .strip_prefix("https://")
        .or_else(|| word.strip_prefix("http://"))
        .unwrap_or(word);
    let (host, path) = rest.split_once('/')?;
    let host = host.to_ascii_lowercase();
    let host = ["www.", "m.", "music."]
        .iter()
        .find_map(|p| host.strip_prefix(p))
        .unwrap_or(&host);
    let candidate = match host {
        "youtu.be" => path.split(['?', '#', '/']).next()?,
        "youtube.com" | "youtube-nocookie.com" => {
            if let Some(q) = path
                .strip_prefix("watch?")
                .or_else(|| path.split_once("watch?").map(|(_, q)| q))
            {
                q.split(['&', '#']).find_map(|kv| kv.strip_prefix("v="))?
            } else {
                let mut parts = path.split('/');
                match parts.next()? {
                    "shorts" | "embed" | "live" | "v" => parts.next()?.split(['?', '#']).next()?,
                    _ => return None,
                }
            }
        }
        _ => return None,
    };
    let ok = candidate.len() == 11
        && candidate
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_');
    ok.then(|| candidate.to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn finds_youtube_links() {
        let t = "watch https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10 and youtu.be/abcdefghijk?si=x, \
                 more https://youtube.com/shorts/ABCDEFGHIJK and again https://youtu.be/dQw4w9WgXcQ";
        assert_eq!(
            youtube_ids(t),
            vec!["dQw4w9WgXcQ", "abcdefghijk", "ABCDEFGHIJK"]
        );
        assert!(youtube_ids("https://example.com/watch?v=dQw4w9WgXcQ").is_empty());
        assert!(youtube_ids("https://youtu.be/short").is_empty());
    }
}
