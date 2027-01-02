//! Message text markup (spec 03 §3.4.1, `format: "markup"`).
//!
//! The only markup parser in the app: the timeline gets ready pieces ([`MarkupSpan`]),
//! notifications and previews get text without markers ([`plain`]).

/// The value of the `format` field for text with markup.
pub const FORMAT_MARKUP: &str = "markup";

/// What replaces a spoiler in notifications and previews.
pub const SPOILER_MASK: &str = "▒▒▒";

/// A piece of formatted text.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct MarkupSpan {
    pub text: String,
    pub bold: bool,
    pub italic: bool,
    pub underline: bool,
    pub strike: bool,
    pub code: bool,
    pub spoiler: bool,
    /// Somebody is called here.
    pub mention: Option<SpanMention>,
}

/// Who is called in a piece of text.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpanMention {
    /// `None`: everybody at once.
    pub user: Option<String>,
    pub me: bool,
}

#[derive(Clone, Copy)]
enum Mark {
    Bold,
    Italic,
    Underline,
    Strike,
    Code,
    Spoiler,
}

/// Markers; long ones before short ones (`**` before `*`).
const MARKS: [(&str, Mark); 6] = [
    ("**", Mark::Bold),
    ("__", Mark::Underline),
    ("~~", Mark::Strike),
    ("||", Mark::Spoiler),
    ("`", Mark::Code),
    ("*", Mark::Italic),
];

/// Whether the text has markup (whether to set `format: "markup"`).
pub fn has_markup(text: &str) -> bool {
    let spans = parse(text);
    spans.len() > 1 || spans.first().is_some_and(|s| s != &plain_span(text))
}

/// Split text into pieces. A marker without a pair is ordinary text.
pub fn parse(text: &str) -> Vec<MarkupSpan> {
    let mut out = Vec::new();
    walk(text, &MarkupSpan::default(), &mut out);
    merge(out)
}

/// Text without markers; spoilers are hidden.
pub fn plain(text: &str) -> String {
    parse(text)
        .into_iter()
        .map(|s| {
            if s.spoiler {
                SPOILER_MASK.to_owned()
            } else {
                s.text
            }
        })
        .collect()
}

fn plain_span(text: &str) -> MarkupSpan {
    MarkupSpan {
        text: text.to_owned(),
        ..MarkupSpan::default()
    }
}

fn walk(text: &str, style: &MarkupSpan, out: &mut Vec<MarkupSpan>) {
    let mut rest = text;
    let mut plain_start = 0;
    let mut i = 0;
    while i < rest.len() {
        if let Some((marker, mark)) = MARKS.iter().find(|(m, _)| rest[i..].starts_with(m))
            && let Some(close) = find_close(rest, i + marker.len(), marker)
        {
            push(out, style, &rest[plain_start..i]);
            let inner = &rest[i + marker.len()..close];
            let mut next = style.clone();
            apply(&mut next, *mark);
            if matches!(mark, Mark::Code) {
                push(out, &next, inner);
            } else {
                walk(inner, &next, out);
            }
            rest = &rest[close + marker.len()..];
            i = 0;
            plain_start = 0;
            continue;
        }
        i += rest[i..].chars().next().map_or(1, char::len_utf8);
    }
    push(out, style, &rest[plain_start..]);
}

/// The closing marker after `from`; there must be text between them. A single `*` is not closed by
/// half of `**`.
fn find_close(text: &str, from: usize, marker: &str) -> Option<usize> {
    let mut i = from;
    while let Some(pos) = text.get(i..)?.find(marker) {
        let at = i + pos;
        let doubled =
            marker == "*" && (text[at + 1..].starts_with('*') || text[..at].ends_with('*'));
        if doubled {
            i = at + 1;
            continue;
        }
        return (at > from).then_some(at);
    }
    None
}

fn apply(s: &mut MarkupSpan, mark: Mark) {
    match mark {
        Mark::Bold => s.bold = true,
        Mark::Italic => s.italic = true,
        Mark::Underline => s.underline = true,
        Mark::Strike => s.strike = true,
        Mark::Code => s.code = true,
        Mark::Spoiler => s.spoiler = true,
    }
}

fn push(out: &mut Vec<MarkupSpan>, style: &MarkupSpan, text: &str) {
    if !text.is_empty() {
        out.push(MarkupSpan {
            text: text.to_owned(),
            ..style.clone()
        });
    }
}

/// Neighbouring pieces with the same formatting become one.
fn merge(spans: Vec<MarkupSpan>) -> Vec<MarkupSpan> {
    let mut out: Vec<MarkupSpan> = Vec::with_capacity(spans.len());
    for s in spans {
        match out.last_mut() {
            Some(last) if same_style(last, &s) => last.text.push_str(&s.text),
            _ => out.push(s),
        }
    }
    out
}

fn same_style(a: &MarkupSpan, b: &MarkupSpan) -> bool {
    (a.bold, a.italic, a.underline, a.strike, a.code, a.spoiler)
        == (b.bold, b.italic, b.underline, b.strike, b.code, b.spoiler)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn styled(text: &str, f: impl FnOnce(&mut MarkupSpan)) -> MarkupSpan {
        let mut s = plain_span(text);
        f(&mut s);
        s
    }

    #[test]
    fn markers_and_nesting() {
        assert_eq!(
            parse("a **bold *and italic* !** `**code**` ||secret||"),
            vec![
                plain_span("a "),
                styled("bold ", |s| s.bold = true),
                styled("and italic", |s| {
                    s.bold = true;
                    s.italic = true;
                }),
                styled(" !", |s| s.bold = true),
                plain_span(" "),
                styled("**code**", |s| s.code = true),
                plain_span(" "),
                styled("secret", |s| s.spoiler = true),
            ]
        );
        assert_eq!(
            parse("__under__ ~~strike~~"),
            vec![
                styled("under", |s| s.underline = true),
                plain_span(" "),
                styled("strike", |s| s.strike = true),
            ]
        );
    }

    #[test]
    fn unpaired_and_empty_markers_stay_text() {
        assert_eq!(parse("2 * 3 = 6"), vec![plain_span("2 * 3 = 6")]);
        assert_eq!(parse("**** and ||"), vec![plain_span("**** and ||")]);
        assert!(!has_markup("just a * star"));
        assert!(has_markup("very *important*"));
    }

    #[test]
    fn plain_hides_spoilers() {
        assert_eq!(plain("answer: ||42||, **exactly**"), "answer: ▒▒▒, exactly");
    }
}
