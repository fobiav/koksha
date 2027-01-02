//! The YouTube player inside the app window: a WebView2 window that lies over a place in the
//! interface and moves with it. The buttons are those of the app; the page has only the picture and
//! obeys through the player API of YouTube. Windows only; on other systems the link opens in the
//! browser.

use serde::Deserialize;

use crate::error::CoreResult;
use crate::net::Http;

/// A place in the app window, screen pixels from the top left corner of its content. `clip` is the
/// visible part (the rest is scrolled away).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Place {
    pub left: i32,
    pub top: i32,
    pub width: i32,
    pub height: i32,
    pub clip_top: i32,
    pub clip_bottom: i32,
    pub visible: bool,
}

/// Where the page with the clip lies: on the server it is opened for, so the player gets a page
/// address, which YouTube wants now (without it the clip shows error 153). The page is given by the
/// app itself and never asked of the server.
const WRAPPER: &str = "/.koksha/clip";

/// The address of the page with the clip for `referer` (`https://host[:port]/…`); `None`: not a web
/// address.
pub fn wrapper_url(referer: &str) -> Option<String> {
    let (scheme, rest) = referer.split_once("://")?;
    if !matches!(scheme, "https" | "http") {
        return None;
    }
    let host = rest.split(['/', '?', '#']).next()?;
    if host.is_empty() || host.contains('@') {
        return None;
    }
    Some(format!("{scheme}://{host}{WRAPPER}"))
}

/// The page: the player over the whole of it. What it is told to do before it is ready it does when
/// it is.
pub const PLAYER: &str = include_str!("player.html");

/// Runs in every frame of the page, also in the one of YouTube: only the frame under the mouse
/// learns of the wheel, and it tells the page.
pub const WHEEL: &str = include_str!("wheel.js");

/// What happened in the player.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClipEventKind {
    Playing,
    Paused,
    /// Loads, or stands at the start.
    Waiting,
    Ended,
    /// The clip cannot be shown here: its owner does not allow it, or there is no connection.
    Refused,
    /// Esc was pressed in the page.
    Escape,
    /// The wheel was turned over the page: it is for what the page lies in.
    Wheel,
    /// There is no page any more.
    Gone,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ClipEvent {
    pub kind: ClipEventKind,
    pub at_ms: u32,
    /// 0: not known yet.
    pub of_ms: u32,
    /// How far the wheel scrolls down, logical pixels.
    pub wheel: i32,
}

impl ClipEvent {
    pub fn only(kind: ClipEventKind) -> ClipEvent {
        ClipEvent {
            kind,
            at_ms: 0,
            of_ms: 0,
            wheel: 0,
        }
    }

    /// From a message of the page.
    pub fn read(message: &str) -> Option<ClipEvent> {
        #[derive(Deserialize)]
        struct Said {
            /// The state by the player API; `None`: an error.
            state: Option<i8>,
            #[serde(default)]
            at: f64,
            #[serde(default)]
            of: f64,
            wheel: Option<f64>,
        }
        let said: Said = serde_json::from_str(message).ok()?;
        // A conversion to a whole number keeps within its limits.
        if let Some(wheel) = said.wheel {
            return Some(ClipEvent {
                wheel: wheel.clamp(-5000.0, 5000.0) as i32,
                ..ClipEvent::only(ClipEventKind::Wheel)
            });
        }
        let kind = match said.state {
            None => return Some(ClipEvent::only(ClipEventKind::Refused)),
            Some(0) => ClipEventKind::Ended,
            Some(1) => ClipEventKind::Playing,
            Some(2) => ClipEventKind::Paused,
            Some(_) => ClipEventKind::Waiting,
        };
        Some(ClipEvent {
            kind,
            at_ms: (said.at * 1000.0) as u32,
            of_ms: (said.of * 1000.0) as u32,
            wheel: 0,
        })
    }
}

/// What the player is asked to do.
#[derive(Debug, Clone, PartialEq)]
pub enum ClipAsk {
    /// Get ready to play this one.
    Cue(String),
    Play(String),
    Resume,
    Pause,
    Seek(f64),
    /// 0…100.
    Volume(f64),
    Stop,
}

impl ClipAsk {
    /// The script for the page; `None`: not an id of a clip.
    pub fn script(&self) -> Option<String> {
        let whole = |v: f64, max: f64| {
            if v.is_finite() {
                v.clamp(0.0, max)
            } else {
                0.0
            }
        };
        Some(match self {
            ClipAsk::Cue(id) => format!("ask('cue','{}')", checked(id)?),
            ClipAsk::Play(id) => format!("ask('play','{}')", checked(id)?),
            ClipAsk::Resume => "ask('resume')".into(),
            ClipAsk::Pause => "ask('pause')".into(),
            ClipAsk::Seek(s) => format!("ask('seek',{})", whole(*s, 1e6)),
            ClipAsk::Volume(v) => format!("ask('volume',{})", whole(*v, 100.0)),
            ClipAsk::Stop => "ask('stop')".into(),
        })
    }
}

/// An id goes into a script and into an address.
fn checked(id: &str) -> Option<&str> {
    let plain = |c: char| c.is_ascii_alphanumeric() || matches!(c, '-' | '_');
    (!id.is_empty() && id.len() <= 32 && id.chars().all(plain)).then_some(id)
}

/// What a clip is called and whose it is.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct ClipInfo {
    pub title: String,
    #[serde(rename = "author_name")]
    pub author: String,
}

pub async fn clip_info(id: &str) -> CoreResult<Option<ClipInfo>> {
    let Some(id) = checked(id) else {
        return Ok(None);
    };
    let url = format!(
        "https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3D{id}"
    );
    let Ok(url) = url.parse() else {
        return Ok(None);
    };
    Http::shared().get_json(url, None).await.map(Some)
}

/// Only web addresses leave the page for the browser.
pub fn external(uri: &str) -> bool {
    uri.starts_with("https://") || uri.starts_with("http://")
}

#[cfg(windows)]
#[path = "windows.rs"]
mod imp;

#[cfg(not(windows))]
mod imp {
    use super::{ClipAsk, ClipEvent, Place};

    pub fn supported() -> bool {
        false
    }

    pub struct Page;

    impl Page {
        pub fn open(_referer: &str, _data_dir: String) -> Option<Page> {
            None
        }

        pub fn listen(&self, _told: impl Fn(ClipEvent) + Send + 'static) {}

        pub fn come(&self) {}

        pub fn place(&self, _place: Place) {}

        pub fn ask(&self, _ask: &ClipAsk) {}
    }
}

pub use imp::{Page, supported};

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_clip_page_lies_on_the_server() {
        assert_eq!(
            wrapper_url("https://chat.example.org/").as_deref(),
            Some("https://chat.example.org/.koksha/clip")
        );
        assert_eq!(
            wrapper_url("http://localhost:3000").as_deref(),
            Some("http://localhost:3000/.koksha/clip")
        );
        assert_eq!(wrapper_url("file:///c:/x"), None);
        assert_eq!(wrapper_url("https://user@host/"), None);
        assert_eq!(wrapper_url("nothing"), None);
    }

    #[test]
    fn the_page_is_asked_only_about_clips() {
        let ask = |id: &str| ClipAsk::Play(id.into()).script();
        assert_eq!(
            ask("dQw4w9WgX-_").as_deref(),
            Some("ask('play','dQw4w9WgX-_')")
        );
        assert_eq!(ask("x');alert('"), None);
        assert_eq!(ask(""), None);
        assert_eq!(
            ClipAsk::Volume(250.0).script().as_deref(),
            Some("ask('volume',100)")
        );
        assert_eq!(
            ClipAsk::Seek(f64::NAN).script().as_deref(),
            Some("ask('seek',0)")
        );
    }

    #[test]
    fn what_the_page_says() {
        let said = ClipEvent::read(r#"{"state":1,"at":2.5,"of":60}"#);
        let wanted = ClipEvent {
            kind: ClipEventKind::Playing,
            at_ms: 2500,
            of_ms: 60000,
            wheel: 0,
        };
        assert_eq!(said, Some(wanted));
        let kind = |m| ClipEvent::read(m).map(|e| e.kind);
        assert_eq!(kind(r#"{"state":-1}"#), Some(ClipEventKind::Waiting));
        assert_eq!(kind(r#"{"error":150}"#), Some(ClipEventKind::Refused));
        assert_eq!(kind("nothing"), None);
        let wheel = ClipEvent::read(r#"{"wheel":-120.5}"#).map(|e| (e.kind, e.wheel));
        assert_eq!(wheel, Some((ClipEventKind::Wheel, -120)));
    }

    #[test]
    fn only_web_addresses_go_to_the_browser() {
        assert!(external("https://www.youtube.com/watch?v=x"));
        assert!(!external("javascript:alert(1)"));
        assert!(!external("file:///c:/windows"));
    }
}
