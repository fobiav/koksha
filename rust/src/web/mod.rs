//! A web page inside the app window (YouTube clips): a WebView2 window that lies over a place in
//! the interface and moves with it. Windows only; on other systems the link opens in the browser.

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

/// The page: the clip `url` in a frame over the whole page.
pub fn wrapper_html(url: &str) -> String {
    let src = url
        .replace('&', "&amp;")
        .replace('"', "&quot;")
        .replace('<', "&lt;")
        .replace('>', "&gt;");
    format!(
        "<!doctype html><html><head><meta charset=\"utf-8\">\
         <meta name=\"referrer\" content=\"strict-origin-when-cross-origin\">\
         <style>html,body{{margin:0;height:100%;background:#000;overflow:hidden}}\
         iframe{{border:0;width:100%;height:100%;display:block}}</style></head><body>\
         <iframe src=\"{src}\" referrerpolicy=\"strict-origin-when-cross-origin\" \
         allow=\"autoplay; encrypted-media; picture-in-picture; fullscreen\" allowfullscreen>\
         </iframe></body></html>"
    )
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
    use super::Place;

    pub fn supported() -> bool {
        false
    }

    pub struct Page;

    impl Page {
        pub fn open(_url: String, _referer: String, _data_dir: String) -> Option<Page> {
            None
        }

        pub fn place(&self, _place: Place) {}

        pub fn failed(&self) -> bool {
            true
        }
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
    fn the_clip_address_cannot_leave_its_attribute() {
        let html = wrapper_html("https://www.youtube.com/embed/x?a=1&b=\"><script>");
        assert!(html.contains(
            "src=\"https://www.youtube.com/embed/x?a=1&amp;b=&quot;&gt;&lt;script&gt;\""
        ));
        assert!(!html.contains("<script>"));
    }

    #[test]
    fn only_web_addresses_go_to_the_browser() {
        assert!(external("https://www.youtube.com/watch?v=x"));
        assert!(!external("javascript:alert(1)"));
        assert!(!external("file:///c:/windows"));
    }
}
