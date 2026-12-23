//! Spelling (a thin layer over [`crate::spell`]).

use flutter_rust_bridge::frb;

use crate::spell;

/// A misspelled word: its place in the text (UTF-16) and suggestions.
#[frb(non_opaque)]
pub struct SpellError {
    pub start: u32,
    pub end: u32,
    pub suggestions: Vec<String>,
}

pub fn spell_check(text: String) -> Vec<SpellError> {
    spell::check(&text)
        .into_iter()
        .map(|m| SpellError {
            start: m.start as u32,
            end: m.end as u32,
            suggestions: m.suggestions,
        })
        .collect()
}

/// No longer count the word as a mistake.
pub fn spell_learn(word: String) {
    spell::learn(&word);
}
