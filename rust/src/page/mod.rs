//! Drawings of viewers as a transparent page for programs that put a stream together (the "Browser"
//! source of OBS). The app itself serves the page, only to this computer and only to those who know
//! the key in the address. The interface draws the same picture as over the screen
//! ([`crate::overlay`]), here it is kept and passed on.

use std::io;
use std::net::{Ipv4Addr, SocketAddr};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;

use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpListener, TcpStream};
use tokio::sync::{mpsc, oneshot};

use crate::overlay::Layer;

const PAGE: &str = include_str!("page.html");

/// Who may reach the page. Other computers would need [`Ipv4Addr::UNSPECIFIED`] here and their names
/// in [`Request::is_for`].
const OPEN_TO: Ipv4Addr = Ipv4Addr::LOCALHOST;

const HEAD_MAX: usize = 16 * 1024;
const HEAD_TIME: Duration = Duration::from_secs(5);

/// Changes waiting for one viewer. Whoever is slower is let go: the page comes back by itself and
/// begins with the whole picture.
const WAITING_MAX: usize = 120;

type Part = Arc<Vec<u8>>;

/// The whole picture as it is now: colours are not multiplied by opacity, as a browser takes them.
#[derive(Default)]
struct Picture {
    size: (u32, u32),
    rgba: Vec<u8>,
}

impl Picture {
    fn put(&mut self, layer: &Layer) {
        if self.size != layer.size {
            self.size = layer.size;
            self.rgba = vec![0; layer.size.0 as usize * layer.size.1 as usize * 4];
        }
        let p = &layer.patch;
        let (row, line) = (self.size.0 as usize * 4, p.width as usize * 4);
        for (n, from) in p.rgba.chunks_exact(line).enumerate() {
            let at = (p.y as usize + n) * row + p.x as usize * 4;
            self.rgba[at..at + line].copy_from_slice(from);
        }
    }

    fn whole(&self) -> Part {
        part(self.size, (0, 0), self.size, &self.rgba)
    }
}

/// What the page is told, see `draw` in `page.html`.
fn part(whole: (u32, u32), at: (u32, u32), size: (u32, u32), rgba: &[u8]) -> Part {
    let numbers = [whole.0, whole.1, at.0, at.1, size.0, size.1];
    let mut out = Vec::with_capacity(numbers.len() * 4 + rgba.len());
    numbers
        .iter()
        .for_each(|n| out.extend_from_slice(&n.to_le_bytes()));
    out.extend_from_slice(rgba);
    Arc::new(out)
}

#[derive(Default)]
struct Shown {
    picture: Picture,
    viewers: Vec<mpsc::Sender<Part>>,
}

impl Shown {
    fn tell(&mut self, part: &Part) {
        self.viewers.retain(|v| v.try_send(part.clone()).is_ok());
    }
}

struct Inner {
    key: String,
    port: u16,
    shown: Mutex<Shown>,
    /// How many programs show the page now.
    watched: Box<dyn Fn(usize) + Send + Sync>,
}

impl Inner {
    fn shown(&self) -> MutexGuard<'_, Shown> {
        self.shown.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn count(&self) {
        let now = {
            let mut shown = self.shown();
            shown.viewers.retain(|v| !v.is_closed());
            shown.viewers.len()
        };
        (self.watched)(now);
    }
}

/// The page while it is served; dropped, it is gone.
pub struct Page {
    inner: Arc<Inner>,
    served: Option<(oneshot::Sender<()>, std::thread::JoinHandle<()>)>,
}

impl Drop for Page {
    /// After this its port is free again.
    fn drop(&mut self) {
        if let Some((stop, thread)) = self.served.take() {
            drop(stop);
            let _ = thread.join();
        }
    }
}

impl Page {
    /// Serves the page at `http://127.0.0.1:<port>/<key>`; with the port 0 the system finds a free
    /// one. `watched` hears how many programs show it.
    pub fn open(
        port: u16,
        key: &str,
        watched: impl Fn(usize) + Send + Sync + 'static,
    ) -> io::Result<Self> {
        let listener = std::net::TcpListener::bind(SocketAddr::from((OPEN_TO, port)))?;
        listener.set_nonblocking(true)?;
        let inner = Arc::new(Inner {
            key: key.to_owned(),
            port: listener.local_addr()?.port(),
            shown: Mutex::default(),
            watched: Box::new(watched),
        });
        let (stop, stopped) = oneshot::channel::<()>();
        let served = inner.clone();
        let runtime = tokio::runtime::Builder::new_current_thread()
            .enable_all()
            .build()?;
        let thread = std::thread::Builder::new()
            .name("koksha-page".into())
            .spawn(move || {
                runtime.block_on(async {
                    let Ok(listener) = TcpListener::from_std(listener) else {
                        return;
                    };
                    tokio::select! {
                        _ = stopped => {}
                        () = accept(listener, served) => {}
                    }
                });
            })?;
        Ok(Self {
            inner,
            served: Some((stop, thread)),
        })
    }

    pub fn port(&self) -> u16 {
        self.inner.port
    }

    /// A change of the picture.
    pub fn show(&self, layer: &Layer) {
        if !layer.is_valid() {
            return;
        }
        let p = &layer.patch;
        let mut shown = self.inner.shown();
        shown.picture.put(layer);
        let part = part(layer.size, (p.x, p.y), (p.width, p.height), &p.rgba);
        shown.tell(&part);
    }

    /// Nothing is shared any more.
    pub fn clear(&self) {
        let mut shown = self.inner.shown();
        shown.picture = Picture::default();
        let nothing = shown.picture.whole();
        shown.tell(&nothing);
    }
}

async fn accept(listener: TcpListener, inner: Arc<Inner>) {
    loop {
        match listener.accept().await {
            Ok((stream, _)) => {
                tokio::spawn(answer(stream, inner.clone()));
            }
            Err(_) => tokio::time::sleep(Duration::from_millis(100)).await,
        }
    }
}

struct Request {
    path: String,
    headers: Vec<(String, String)>,
}

impl Request {
    async fn read(stream: &mut TcpStream) -> Option<Self> {
        let mut head = Vec::new();
        while !head.windows(4).any(|w| w == b"\r\n\r\n") {
            if head.len() > HEAD_MAX || stream.read_buf(&mut head).await.ok()? == 0 {
                return None;
            }
        }
        Self::parse(std::str::from_utf8(&head).ok()?)
    }

    fn parse(head: &str) -> Option<Self> {
        let mut lines = head.split("\r\n");
        let mut first = lines.next()?.split(' ');
        let path = (first.next()? == "GET").then(|| first.next())??;
        Some(Self {
            path: path.to_owned(),
            headers: lines
                .map_while(|l| l.split_once(':'))
                .map(|(name, value)| (name.to_ascii_lowercase(), value.trim().to_owned()))
                .collect(),
        })
    }

    fn header(&self, name: &str) -> Option<&str> {
        let found = self.headers.iter().find(|(n, _)| n == name);
        found.map(|(_, v)| v.as_str())
    }

    /// Asked for by the address the person was given. A site could point its own name at this
    /// computer, but not change what the browser writes here.
    fn is_for(&self, port: u16) -> bool {
        self.header("host")
            .is_some_and(|h| h == format!("{OPEN_TO}:{port}") || h == format!("localhost:{port}"))
    }

    /// Asked for by another site open in a browser of this computer.
    fn is_foreign(&self) -> bool {
        self.header("sec-fetch-site")
            .is_some_and(|s| s != "same-origin" && s != "none")
    }
}

async fn answer(mut stream: TcpStream, inner: Arc<Inner>) {
    let request = tokio::time::timeout(HEAD_TIME, Request::read(&mut stream)).await;
    let Ok(Some(request)) = request else { return };
    let allowed = request.is_for(inner.port) && !request.is_foreign();
    let rest = request
        .path
        .strip_prefix('/')
        .and_then(|p| p.strip_prefix(inner.key.as_str()))
        .filter(|_| allowed);
    match rest {
        Some("") => {
            let head = head("200 OK", "text/html; charset=utf-8");
            let _ = stream.write_all(format!("{head}{PAGE}").as_bytes()).await;
        }
        Some("/live") => live(stream, &inner).await,
        _ => {
            let head = head("404 Not Found", "text/plain");
            let _ = stream.write_all(head.as_bytes()).await;
        }
    }
}

fn head(status: &str, kind: &str) -> String {
    format!(
        "HTTP/1.1 {status}\r\n\
         Content-Type: {kind}\r\n\
         Cache-Control: no-store\r\n\
         Content-Security-Policy: default-src 'none'; script-src 'unsafe-inline'; \
         style-src 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'\r\n\
         Cross-Origin-Resource-Policy: same-origin\r\n\
         Referrer-Policy: no-referrer\r\n\
         X-Content-Type-Options: nosniff\r\n\
         Connection: close\r\n\r\n"
    )
}

/// The picture and its changes until the program goes away.
async fn live(mut stream: TcpStream, inner: &Inner) {
    let (tell, mut parts) = mpsc::channel(WAITING_MAX);
    let whole = {
        let mut shown = inner.shown();
        shown.viewers.push(tell);
        shown.picture.whole()
    };
    inner.count();
    let (mut from, mut to) = stream.split();
    let send = async {
        to.write_all(head("200 OK", "application/octet-stream").as_bytes())
            .await?;
        to.write_all(&whole).await?;
        while let Some(p) = parts.recv().await {
            to.write_all(&p).await?;
        }
        io::Result::Ok(())
    };
    // The page asks for nothing more: the end of what it says is its end.
    let gone = async { while from.read(&mut [0; 64]).await.is_ok_and(|n| n > 0) {} };
    tokio::select! {
        _ = send => {}
        () = gone => {}
    }
    drop(parts);
    inner.count();
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::overlay::Patch;
    use std::io::{Read, Write};
    use std::sync::mpsc::{Receiver, channel};

    fn open() -> (Page, Receiver<usize>) {
        let (tell, watched) = channel();
        let page = Page::open(0, "key", move |n| {
            let _ = tell.send(n);
        });
        (page.expect("served"), watched)
    }

    fn ask(port: u16, path: &str, host: &str, more: &str) -> std::net::TcpStream {
        let mut s = std::net::TcpStream::connect((OPEN_TO, port)).expect("connected");
        s.set_read_timeout(Some(Duration::from_secs(5)))
            .expect("timeout");
        write!(s, "GET {path} HTTP/1.1\r\nHost: {host}\r\n{more}\r\n").expect("asked");
        s
    }

    fn status(port: u16, path: &str, host: &str, more: &str) -> String {
        let mut text = String::new();
        let _ = ask(port, path, host, more).read_to_string(&mut text);
        text.split(' ').nth(1).unwrap_or_default().to_owned()
    }

    fn layer(at: (u32, u32), size: (u32, u32), colour: u8) -> Layer {
        Layer {
            size: (3, 2),
            patch: Patch {
                x: at.0,
                y: at.1,
                width: size.0,
                height: size.1,
                rgba: vec![colour; (size.0 * size.1 * 4) as usize],
            },
            empty: false,
        }
    }

    #[test]
    fn only_the_link_opens_the_page() {
        let (page, _) = open();
        let port = page.port();
        let host = format!("127.0.0.1:{port}");
        assert_eq!(status(port, "/key", &host, ""), "200");
        assert_eq!(status(port, "/", &host, ""), "404");
        assert_eq!(status(port, "/keys", &host, ""), "404");
        assert_eq!(status(port, "/other/live", &host, ""), "404");
        assert_eq!(status(port, "/key", "evil.example", ""), "404");
        let foreign = "Sec-Fetch-Site: cross-site\r\n";
        assert_eq!(status(port, "/key/live", &host, foreign), "404");
    }

    #[test]
    fn a_program_gets_the_whole_picture_and_then_its_changes() {
        let (page, watched) = open();
        let wait = || watched.recv_timeout(Duration::from_secs(5)).expect("told");
        page.show(&layer((0, 0), (1, 1), 7));
        let host = format!("127.0.0.1:{}", page.port());
        let mut s = ask(page.port(), "/key/live", &host, "");
        assert_eq!(wait(), 1);
        page.show(&layer((1, 1), (2, 1), 9));
        page.clear();

        let mut head = Vec::new();
        while !head.ends_with(b"\r\n\r\n") {
            let mut b = [0];
            s.read_exact(&mut b).expect("head");
            head.push(b[0]);
        }
        let mut next = || {
            let mut numbers = [0; 24];
            s.read_exact(&mut numbers).expect("numbers");
            let n: Vec<u32> = numbers
                .as_chunks()
                .0
                .iter()
                .map(|c| u32::from_le_bytes(*c))
                .collect();
            let mut rgba = vec![0; (n[4] * n[5] * 4) as usize];
            s.read_exact(&mut rgba).expect("pixels");
            (n, rgba)
        };
        let (numbers, rgba) = next();
        assert_eq!(numbers, [3, 2, 0, 0, 3, 2]);
        assert_eq!((rgba[0], rgba[4]), (7, 0));
        assert_eq!(next(), (vec![3, 2, 1, 1, 2, 1], vec![9; 8]));
        assert_eq!(next(), (vec![0; 6], vec![]));
        drop(s);
        assert_eq!(wait(), 0);
    }

    #[test]
    fn a_closed_page_frees_its_place() {
        let (page, _) = open();
        let port = page.port();
        assert!(Page::open(port, "key", |_| {}).is_err(), "taken");
        drop(page);
        assert!(Page::open(port, "key", |_| {}).is_ok(), "at once");
    }
}
