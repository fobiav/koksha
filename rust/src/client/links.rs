//! Links in message text: YouTube clips for cards (spec 03 §3.4.3) and invites to spaces (§3.9).

use super::SpaceInviteCard;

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

/// The first invite to a space in the text.
pub fn space_invite(text: &str) -> Option<SpaceInviteCard> {
    text.split_whitespace().find_map(|word| {
        let code = crate::account::parse_invite(word)?.space?;
        Some(SpaceInviteCard {
            name: code
                .name
                .unwrap_or_else(|| code.space.rsplit('@').next().unwrap_or_default().to_owned()),
            space: code.space,
            code: code.code,
            history: code.history,
            alone: word.len() == text.trim().len(),
        })
    })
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
    fn finds_an_invite_to_a_space() {
        let link = "https://a.org/join#space=%21s%40a.org&code=X&name=Good+friends";
        let i = space_invite(link).expect("invite");
        assert_eq!((i.name.as_str(), i.alone), ("Good friends", true));
        let i = space_invite("come https://a.org/join#space=%21s%40a.org&code=X").expect("invite");
        assert_eq!((i.name.as_str(), i.alone), ("a.org", false));
        assert_eq!(space_invite("https://a.org/join#invite=X"), None);
    }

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
