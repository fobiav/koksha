//! Lines of the core for the journal of the app. The journal itself (`lib/core/log.dart`) is kept by
//! the interface: it works even when the core does not start, and hides addresses before writing.

use std::sync::{Mutex, MutexGuard};

/// A line: the part of the app and what has happened.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Line {
    pub topic: &'static str,
    pub text: String,
}

type Listener = Box<dyn Fn(Line) + Send>;

enum Out {
    /// Nobody listens yet.
    Early(Vec<Line>),
    Open(Listener),
}

/// So many lines wait for the one who listens.
const EARLY_MOST: usize = 200;

static OUT: Mutex<Out> = Mutex::new(Out::Early(Vec::new()));

fn out() -> MutexGuard<'static, Out> {
    OUT.lock().unwrap_or_else(|e| e.into_inner())
}

/// Never message text, keys, tokens or passwords.
pub fn add(topic: &'static str, text: impl Into<String>) {
    let line = Line {
        topic,
        text: text.into(),
    };
    match &mut *out() {
        Out::Early(lines) if lines.len() < EARLY_MOST => lines.push(line),
        Out::Early(_) => {}
        Out::Open(listener) => listener(line),
    }
}

/// Everything from now on, and what has been waiting, goes to `listener`.
pub fn listen(listener: impl Fn(Line) + Send + 'static) {
    let mut out = out();
    if let Out::Early(lines) = &mut *out {
        std::mem::take(lines).into_iter().for_each(&listener);
    }
    *out = Out::Open(Box::new(listener));
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Arc;

    #[test]
    fn early_lines_wait_for_the_listener() {
        add("Test", "early");
        let heard = Arc::new(Mutex::new(Vec::new()));
        let to = heard.clone();
        listen(move |line| to.lock().expect("lock").push(line));
        add("Test", "late");
        let heard = heard.lock().expect("lock");
        // Other tests of the process write here too.
        let own: Vec<_> = heard
            .iter()
            .filter(|l| l.topic == "Test")
            .map(|l| l.text.as_str())
            .collect();
        assert_eq!(own, ["early", "late"]);
    }
}
