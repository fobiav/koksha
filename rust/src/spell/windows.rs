use std::collections::HashMap;
use std::sync::Mutex;

use windows::Win32::Globalization::{ISpellChecker, ISpellCheckerFactory, SpellCheckerFactory};
use windows::Win32::System::Com::{
    CLSCTX_INPROC_SERVER, COINIT_MULTITHREADED, CoCreateInstance, CoInitializeEx, CoTaskMemFree,
    IEnumString,
};
use windows::core::{HSTRING, PWSTR};

use super::Script;

/// How many suggestions to offer.
const SUGGESTIONS: usize = 6;
/// How many words to remember, so as not to ask the system at every letter.
const REMEMBER: usize = 4000;

type Known = HashMap<String, Option<Vec<String>>>;

static KNOWN: Mutex<Option<Known>> = Mutex::new(None);

thread_local! {
    /// Installed dictionaries, one for each language.
    static CHECKERS: Vec<(Script, ISpellChecker)> = create().unwrap_or_default();
}

fn known<T>(f: impl FnOnce(&mut Known) -> T) -> T {
    f(KNOWN
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .get_or_insert_default())
}

fn with<T>(script: Script, mut f: impl FnMut(&ISpellChecker) -> T) -> Vec<T> {
    CHECKERS.with(|all| {
        all.iter()
            .filter(|(s, _)| *s == script)
            .map(|(_, c)| f(c))
            .collect()
    })
}

fn create() -> Option<Vec<(Script, ISpellChecker)>> {
    // SAFETY: ordinary creation of system COM objects in our own thread; strings given by the
    // system are freed by us.
    unsafe {
        let _ = CoInitializeEx(None, COINIT_MULTITHREADED);
        let factory: ISpellCheckerFactory =
            CoCreateInstance(&SpellCheckerFactory, None, CLSCTX_INPROC_SERVER).ok()?;
        let tags = strings(&factory.SupportedLanguages().ok()?, usize::MAX);
        let mut seen = Vec::new();
        let mut out = Vec::new();
        for tag in tags {
            let language = tag.split('-').next().unwrap_or(&tag).to_owned();
            let Some(script) = Script::of_tag(&tag) else {
                continue;
            };
            if seen.contains(&language) {
                continue;
            }
            if let Ok(c) = factory.CreateSpellChecker(&HSTRING::from(tag.as_str())) {
                seen.push(language);
                out.push((script, c));
            }
        }
        Some(out)
    }
}

/// Up to `limit` strings of a system list.
///
/// # Safety
/// The list must come from the system: every string of it is freed here.
unsafe fn strings(list: &IEnumString, limit: usize) -> Vec<String> {
    let mut out = Vec::new();
    while out.len() < limit {
        let mut next = [PWSTR::null()];
        // SAFETY: the array lives during the call.
        if unsafe { list.Next(&mut next, None) }.is_err() || next[0].is_null() {
            break;
        }
        // SAFETY: the system gave a string that ends with zero, nobody else frees it.
        unsafe {
            if let Ok(s) = next[0].to_string() {
                out.push(s);
            }
            CoTaskMemFree(Some(next[0].0.cast()));
        }
    }
    out
}

/// `None`: the word is right (or there is no dictionary).
pub fn suggestions(word: &str, script: Script) -> Option<Vec<String>> {
    if let Some(v) = known(|k| k.get(word).cloned()) {
        return v;
    }
    let answers = with(script, |c| ask(c, word));
    // One dictionary that knows the word is enough.
    let found = if answers.is_empty() || answers.iter().any(Option::is_none) {
        None
    } else {
        Some(merge(answers.into_iter().flatten().collect()))
    };
    known(|k| {
        if k.len() > REMEMBER {
            k.clear();
        }
        k.insert(word.to_owned(), found.clone());
    });
    found
}

/// Suggestions of several dictionaries in turn: the best of each first.
fn merge(lists: Vec<Vec<String>>) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    for i in 0..SUGGESTIONS {
        for s in lists.iter().filter_map(|l| l.get(i)) {
            if out.len() < SUGGESTIONS && !out.contains(s) {
                out.push(s.clone());
            }
        }
    }
    out
}

fn ask(checker: &ISpellChecker, word: &str) -> Option<Vec<String>> {
    let text = HSTRING::from(word);
    // SAFETY: calls of a live system object; the list of strings comes from the system.
    unsafe {
        let mut error = None;
        // S_FALSE means no mistakes.
        let _ = checker.Check(&text).ok()?.Next(&mut error);
        error?;
        Some(strings(&checker.Suggest(&text).ok()?, SUGGESTIONS))
    }
}

pub fn learn(word: &str, script: Script) {
    // SAFETY: writes to the user's dictionary.
    with(script, |c| unsafe {
        let _ = c.Add(&HSTRING::from(word));
    });
    known(|k| k.remove(word));
}
