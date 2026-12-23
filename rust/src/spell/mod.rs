//! Spelling with the system dictionaries (Windows, `ISpellChecker`). A word is checked with the
//! installed dictionaries of its script and is right if any of them knows it, so people who write
//! in several languages do not switch anything. Finds no mistakes on other systems.

/// A misspelled word: its place in the text in UTF-16 units and replacements.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Misspelled {
    pub start: usize,
    pub end: usize,
    pub suggestions: Vec<String>,
}

/// The script of a word: it decides which dictionaries to ask.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Script {
    Latin,
    Cyrillic,
}

impl Script {
    /// The script of a dictionary by its language tag; `None`: words of it are not checked.
    #[cfg_attr(not(windows), allow(dead_code))]
    fn of_tag(tag: &str) -> Option<Self> {
        if tag.contains("-Cyrl") {
            return Some(Self::Cyrillic);
        }
        match tag.split('-').next().unwrap_or(tag) {
            "ru" | "uk" | "be" | "bg" | "mk" | "kk" | "ky" | "mn" | "tg" | "tt" => {
                Some(Self::Cyrillic)
            }
            "ar" | "he" | "fa" | "ur" | "el" | "hy" | "ka" | "hi" | "bn" | "mr" | "ne" | "gu"
            | "pa" | "ta" | "te" | "kn" | "ml" | "si" | "th" | "km" | "lo" | "am" | "zh" | "ja"
            | "ko" => None,
            _ => Some(Self::Latin),
        }
    }
}

/// Words of the text worth checking: place (UTF-16), the word itself and its script. Links,
/// addresses, mentions and words with digits are skipped.
pub fn words(text: &str) -> Vec<(usize, usize, String, Script)> {
    let mut out = Vec::new();
    let mut at = 0;
    for chunk in text.split_inclusive(char::is_whitespace) {
        let len = chunk.encode_utf16().count();
        let skip = chunk.contains("://")
            || chunk.contains('@')
            || chunk.contains('_')
            || chunk.contains('`')
            || chunk.trim().trim_end_matches(['.', ',']).contains('.');
        if !skip {
            split(chunk, at, &mut out);
        }
        at += len;
    }
    out
}

fn split(chunk: &str, base: usize, out: &mut Vec<(usize, usize, String, Script)>) {
    let mut at = base;
    let mut word = String::new();
    let mut start = base;
    for c in chunk.chars().chain(std::iter::once(' ')) {
        if c.is_alphanumeric() || (!word.is_empty() && matches!(c, '-' | '\'' | '’')) {
            if word.is_empty() {
                start = at;
            }
            word.push(c);
        } else if !word.is_empty() {
            let w = word.trim_end_matches(['-', '\'', '’']);
            if let Some(script) = script(w) {
                out.push((
                    start,
                    start + w.encode_utf16().count(),
                    w.to_owned(),
                    script,
                ));
            }
            word.clear();
        }
        at += c.len_utf16();
    }
}

fn script(word: &str) -> Option<Script> {
    if word.chars().count() < 2 || word.chars().any(char::is_numeric) {
        return None;
    }
    // The dictionary does not know abbreviations in capitals (USB).
    if word.chars().all(|c| !c.is_lowercase()) {
        return None;
    }
    let all = |f: fn(char) -> bool| word.chars().filter(|c| c.is_alphabetic()).all(f);
    if all(|c| matches!(c, '\u{400}'..='\u{52F}')) {
        Some(Script::Cyrillic)
    } else if all(|c| c <= '\u{24F}' || matches!(c, '\u{1E00}'..='\u{1EFF}')) {
        Some(Script::Latin)
    } else {
        None
    }
}

/// Mistakes in the text.
pub fn check(text: &str) -> Vec<Misspelled> {
    words(text)
        .into_iter()
        .filter_map(|(start, end, word, script)| {
            imp::suggestions(&word, script).map(|suggestions| Misspelled {
                start,
                end,
                suggestions,
            })
        })
        .collect()
}

/// Remember a word in the user's dictionary.
pub fn learn(word: &str) {
    if let Some(script) = script(word) {
        imp::learn(word, script);
    }
}

#[cfg(windows)]
#[path = "windows.rs"]
mod imp;

#[cfg(not(windows))]
mod imp {
    use super::Script;

    pub fn suggestions(_word: &str, _script: Script) -> Option<Vec<String>> {
        None
    }

    pub fn learn(_word: &str, _script: Script) {}
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn words_with_places_and_scripts() {
        let found: Vec<_> = words(
            "\u{41F}\u{440}\u{435}\u{432}\u{435}\u{442} 😀 world, \u{43A}\u{442}\u{43E}-\u{442}\u{43E} https://a.b/c v2 USB x@y main.rs",
        );
        assert_eq!(
            found,
            [
                (
                    0,
                    6,
                    "\u{41F}\u{440}\u{435}\u{432}\u{435}\u{442}".into(),
                    Script::Cyrillic
                ),
                (10, 15, "world".into(), Script::Latin),
                (
                    17,
                    23,
                    "\u{43A}\u{442}\u{43E}-\u{442}\u{43E}".into(),
                    Script::Cyrillic
                ),
            ]
        );
    }

    #[test]
    fn dictionaries_by_script() {
        assert_eq!(Script::of_tag("en-US"), Some(Script::Latin));
        assert_eq!(Script::of_tag("uk-UA"), Some(Script::Cyrillic));
        assert_eq!(Script::of_tag("sr-Cyrl-RS"), Some(Script::Cyrillic));
        assert_eq!(Script::of_tag("ja-JP"), None);
    }
}
