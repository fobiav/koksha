use std::sync::{Arc, OnceLock};
use std::time::{Duration, Instant};

use koksha_proto::ApiError;
use reqwest::Method;
use serde::Serialize;
use serde::de::DeserializeOwned;
use url::Url;

use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::journal;

const TIMEOUT: Duration = Duration::from_secs(10);
/// Files take longer than ordinary requests.
const FILE_TIMEOUT: Duration = Duration::from_secs(600);
/// An answer that takes longer is worth a line in the journal.
const SLOW: Duration = Duration::from_secs(3);
const USER_AGENT: &str = concat!("Koksha/", env!("CARGO_PKG_VERSION"));

/// The HTTP client of the core. One for the whole app.
#[derive(Clone)]
pub struct Http {
    client: reqwest::Client,
}

impl Http {
    /// The shared client (created on first use).
    pub fn shared() -> &'static Http {
        static HTTP: OnceLock<Http> = OnceLock::new();
        HTTP.get_or_init(|| Http::new().expect("the HTTP client is created with fixed settings"))
    }

    fn new() -> reqwest::Result<Self> {
        let client = reqwest::Client::builder()
            .tls_backend_preconfigured(tls_config())
            .timeout(TIMEOUT)
            .user_agent(USER_AGENT)
            .build()?;
        Ok(Self { client })
    }

    /// GET with JSON parsing. Server errors in the protocol format become [`CoreErrorKind::Api`],
    /// an answer in another format becomes [`CoreErrorKind::NotKoksha`].
    pub async fn get_json<T: DeserializeOwned>(
        &self,
        url: Url,
        token: Option<&str>,
    ) -> CoreResult<T> {
        let body = self
            .send(Method::GET, url.clone(), token, Body::None)
            .await?;
        parse(&url, &body)
    }

    /// A request with a JSON body and parsing of the answer.
    pub async fn json<B: Serialize, T: DeserializeOwned>(
        &self,
        method: Method,
        url: Url,
        token: Option<&str>,
        body: &B,
    ) -> CoreResult<T> {
        let bytes = self.send(method, url.clone(), token, json(body)?).await?;
        parse(&url, &bytes)
    }

    /// A request whose answer is not needed (usually `204 No Content`).
    pub async fn call<B: Serialize>(
        &self,
        method: Method,
        url: Url,
        token: Option<&str>,
        body: Option<&B>,
    ) -> CoreResult<()> {
        let body = match body {
            Some(b) => json(b)?,
            None => Body::None,
        };
        self.send(method, url, token, body).await.map(|_| ())
    }

    /// Uploading bytes (files) with parsing of the JSON answer.
    pub async fn upload<T: DeserializeOwned>(
        &self,
        url: Url,
        token: &str,
        data: Vec<u8>,
    ) -> CoreResult<T> {
        let bytes = self
            .send(Method::POST, url.clone(), Some(token), Body::Bytes(data))
            .await?;
        parse(&url, &bytes)
    }

    /// Downloading bytes (files).
    pub async fn download(&self, url: Url, token: &str) -> CoreResult<bytes::Bytes> {
        self.send(Method::GET, url, Some(token), Body::Download)
            .await
    }

    /// Downloading a public file to disk, at most `size` bytes. `progress` gets the bytes received.
    pub async fn save(
        &self,
        url: Url,
        to: &std::path::Path,
        size: u64,
        progress: impl Fn(u64),
    ) -> CoreResult<()> {
        use tokio::io::AsyncWriteExt;
        let network =
            |e: reqwest::Error| CoreError::new(CoreErrorKind::Network, format!("{url}: {e}"));
        let disk = |e: std::io::Error| CoreError::new(CoreErrorKind::Io, e.to_string());
        let mut res = self
            .client
            .get(url.clone())
            .timeout(FILE_TIMEOUT)
            .send()
            .await
            .and_then(reqwest::Response::error_for_status)
            .map_err(network)?;
        let mut file = tokio::fs::File::create(to).await.map_err(disk)?;
        let mut done = 0;
        while let Some(chunk) = res.chunk().await.map_err(network)? {
            done += chunk.len() as u64;
            if done > size {
                return Err(CoreError::new(
                    CoreErrorKind::NotKoksha,
                    format!("{url}: larger than announced"),
                ));
            }
            file.write_all(&chunk).await.map_err(disk)?;
            progress(done);
        }
        file.flush().await.map_err(disk)
    }

    /// Sending a request; a successful answer gives the body, an error gives [`CoreError`]. Errors and
    /// long waits are written to the journal.
    async fn send(
        &self,
        method: Method,
        url: Url,
        token: Option<&str>,
        body: Body,
    ) -> CoreResult<bytes::Bytes> {
        let what = format!("{method} {}", place(&url));
        // Files take as long as they take.
        let file = matches!(body, Body::Bytes(_) | Body::Download);
        let started = Instant::now();
        let result = self.exchange(method, url, token, body).await;
        let took = started.elapsed();
        match &result {
            Err(e) => journal::add(
                "Request",
                format!("{what} failed in {} ms: {e}", took.as_millis()),
            ),
            Ok(_) if took > SLOW && !file => {
                journal::add("Request", format!("{what} took {} ms", took.as_millis()));
            }
            Ok(_) => {}
        }
        result
    }

    async fn exchange(
        &self,
        method: Method,
        url: Url,
        token: Option<&str>,
        body: Body,
    ) -> CoreResult<bytes::Bytes> {
        let mut req = self.client.request(method, url.clone());
        if let Some(t) = token {
            req = req.bearer_auth(t);
        }
        req = match body {
            Body::None => req,
            Body::Json(b) => req
                .header(reqwest::header::CONTENT_TYPE, "application/json")
                .body(b),
            Body::Bytes(b) => req
                .header(reqwest::header::CONTENT_TYPE, "application/octet-stream")
                .timeout(FILE_TIMEOUT)
                .body(b),
            Body::Download => req.timeout(FILE_TIMEOUT),
        };
        let res = req
            .send()
            .await
            .map_err(|e| CoreError::new(CoreErrorKind::Network, format!("{url}: {e}")))?;
        let status = res.status();
        let bytes = res
            .bytes()
            .await
            .map_err(|e| CoreError::new(CoreErrorKind::Network, format!("{url}: {e}")))?;
        if status.is_success() {
            return Ok(bytes);
        }
        match serde_json::from_slice::<ApiError>(&bytes) {
            Ok(api) => Err(CoreError {
                moved_to: api.moved.map(|m| m.to),
                ..CoreError::api(api.code, api.message)
            }),
            Err(_) => Err(CoreError::new(
                CoreErrorKind::NotKoksha,
                format!("{url}: HTTP {status}"),
            )),
        }
    }
}

enum Body {
    None,
    Json(Vec<u8>),
    Bytes(Vec<u8>),
    Download,
}

fn json<B: Serialize>(body: &B) -> CoreResult<Body> {
    serde_json::to_vec(body)
        .map(Body::Json)
        .map_err(|e| CoreError::new(CoreErrorKind::Api, e.to_string()))
}

/// TLS settings shared by HTTP and WebSocket.
// ring instead of aws-lc-rs: builds for Windows and Android without cmake and nasm.
#[allow(deprecated)]
pub fn tls_config() -> rustls::ClientConfig {
    let roots = rustls::RootCertStore {
        roots: webpki_roots::TLS_SERVER_ROOTS.to_vec(),
    };
    rustls::ClientConfig::builder_with_provider(Arc::new(rustls::crypto::ring::default_provider()))
        .with_safe_default_protocol_versions()
        .expect("ring supports TLS 1.2 and 1.3")
        .with_root_certificates(roots)
        .with_no_client_auth()
}

pub(super) fn parse<T: DeserializeOwned>(url: &Url, body: &[u8]) -> CoreResult<T> {
    serde_json::from_slice(body)
        .map_err(|e| CoreError::new(CoreErrorKind::NotKoksha, format!("{url}: {e}")))
}

/// Where a request goes, for the journal: names of the API stay, ids and addresses become `*`.
fn place(url: &Url) -> String {
    let known = |s: &str| {
        s.chars()
            .all(|c| c.is_ascii_lowercase() || "_-".contains(c))
            || s == "v0"
    };
    url.path_segments()
        .into_iter()
        .flatten()
        .map(|s| if known(s) { s } else { "*" })
        .collect::<Vec<_>>()
        .join("/")
}

/// Turns what a person typed into a server address: `example.org` → `https://example.org/`, the
/// path is dropped.
pub fn normalize_server_url(input: &str) -> CoreResult<Url> {
    let s = input.trim();
    if s.is_empty() {
        return Err(CoreError::new(CoreErrorKind::InvalidUrl, "empty address"));
    }
    let with_scheme = if s.contains("://") {
        s.to_owned()
    } else {
        format!("https://{s}")
    };
    let mut url = Url::parse(&with_scheme)
        .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
    if !matches!(url.scheme(), "http" | "https") || url.host().is_none() {
        return Err(CoreError::new(
            CoreErrorKind::InvalidUrl,
            format!("{s}: an http(s) address is needed"),
        ));
    }
    url.set_path("/");
    url.set_query(None);
    url.set_fragment(None);
    Ok(url)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_journal_gets_no_ids() {
        let u =
            Url::parse("https://a.org/api/v0/rooms/!r1@a.org/send/x%2Fy?before=5").expect("url");
        assert_eq!(place(&u), "api/v0/rooms/*/send/*");
    }

    #[test]
    fn adds_scheme_and_drops_path() {
        let u = normalize_server_url(" example.org/some/page?x=1 ").expect("url");
        assert_eq!(u.as_str(), "https://example.org/");
    }

    #[test]
    fn keeps_http_and_port() {
        let u = normalize_server_url("http://127.0.0.1:3000").expect("url");
        assert_eq!(u.as_str(), "http://127.0.0.1:3000/");
    }

    #[test]
    fn rejects_garbage() {
        assert_eq!(
            normalize_server_url("").expect_err("empty").kind,
            CoreErrorKind::InvalidUrl
        );
        assert_eq!(
            normalize_server_url("ftp://x").expect_err("ftp").kind,
            CoreErrorKind::InvalidUrl
        );
    }
}
