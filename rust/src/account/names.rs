//! How a person is named. Others get one ready name in the signed profile; what it is made of
//! (nickname, first and last name, the look) is kept in the own open settings.

use super::flows::{patch_prefs, set_display_name};
use super::types::{NameStyle, Names, Session};
use crate::error::CoreResult;

/// The longest name a profile may have.
const MAX: usize = 64;

impl NameStyle {
    const ALL: [(&'static str, NameStyle); 5] = [
        ("nickname", NameStyle::Nickname),
        ("between", NameStyle::Between),
        ("full", NameStyle::Full),
        ("nickname_full", NameStyle::NicknameFull),
        ("first", NameStyle::First),
    ];

    fn key(self) -> &'static str {
        Self::ALL
            .iter()
            .find(|(_, s)| *s == self)
            .map_or("nickname", |(k, _)| k)
    }
}

/// The names from the open settings; `shown` is the name in the profile: it is the nickname until
/// something else is chosen.
pub(super) fn from_prefs(prefs: &serde_json::Value, shown: &str) -> Names {
    let text = |k: &str| prefs.get(k).and_then(|v| v.as_str()).unwrap_or_default();
    let nickname = text("nickname");
    Names {
        nickname: if nickname.is_empty() { shown } else { nickname }.to_owned(),
        first: text("first_name").to_owned(),
        last: text("last_name").to_owned(),
        style: NameStyle::ALL
            .iter()
            .find(|(k, _)| *k == text("name_style"))
            .map_or(NameStyle::Nickname, |(_, s)| *s),
    }
}

/// The name others see.
pub fn compose_name(names: &Names) -> String {
    let (nick, first, last) = (names.nickname.trim(), names.first.trim(), names.last.trim());
    let full = format!("{first} {last}").trim().to_owned();
    let name = match names.style {
        _ if full.is_empty() => nick.to_owned(),
        NameStyle::Nickname => nick.to_owned(),
        NameStyle::Between => format!("{first} \"{nick}\" {last}").trim().to_owned(),
        NameStyle::Full => full,
        NameStyle::NicknameFull => format!("{nick} ({full})"),
        NameStyle::First if first.is_empty() => full,
        NameStyle::First => first.to_owned(),
    };
    name.chars().take(MAX).collect()
}

/// Save the names and put the composed one into the profile. Returns the session with it.
pub async fn set_names(session: &Session, names: &Names) -> CoreResult<Session> {
    let cut = |s: &str| s.trim().chars().take(MAX).collect::<String>();
    // The profile goes first: it checks the name, and an empty one must not be saved.
    let next = set_display_name(session, &compose_name(names)).await?;
    patch_prefs(
        session,
        [
            ("nickname", cut(&names.nickname).into()),
            ("first_name", cut(&names.first).into()),
            ("last_name", cut(&names.last).into()),
            ("name_style", names.style.key().into()),
        ],
    )
    .await?;
    Ok(next)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_look_of_the_name() {
        let name = |style, first: &str, last: &str| {
            compose_name(&Names {
                nickname: "Fox 🦊".into(),
                first: first.into(),
                last: last.into(),
                style,
            })
        };
        let anna = |style| name(style, "Anna", "Brown");
        assert_eq!(anna(NameStyle::Nickname), "Fox 🦊");
        assert_eq!(anna(NameStyle::Between), "Anna \"Fox 🦊\" Brown");
        assert_eq!(anna(NameStyle::Full), "Anna Brown");
        assert_eq!(anna(NameStyle::NicknameFull), "Fox 🦊 (Anna Brown)");
        assert_eq!(anna(NameStyle::First), "Anna");
        // Only a part is filled in.
        assert_eq!(name(NameStyle::Between, "Anna", ""), "Anna \"Fox 🦊\"");
        assert_eq!(name(NameStyle::First, "", "Brown"), "Brown");
        assert_eq!(name(NameStyle::Full, " ", ""), "Fox 🦊");
        let long = name(NameStyle::Full, &"a".repeat(64), "b");
        assert_eq!(long.chars().count(), MAX);
    }
}
