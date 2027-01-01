//! Requests to the API of the own server for the logged-in account: address, token and building
//! `/api/v0/...` paths with proper escaping (room and event ids have `!`, `$` and `@`).

use serde::Serialize;
use serde::de::DeserializeOwned;
use url::Url;

use super::http::parse;
use super::{Http, Method};
use crate::error::{CoreError, CoreErrorKind, CoreResult};

#[derive(Clone)]
pub struct ApiClient {
    base: Url,
    token: String,
}

impl ApiClient {
    pub fn new(api_url: &str, token: &str) -> CoreResult<Self> {
        let base = Url::parse(api_url)
            .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
        Ok(Self {
            base,
            token: token.to_owned(),
        })
    }

    pub fn token(&self) -> &str {
        &self.token
    }

    /// Server address without the API path.
    pub fn base(&self) -> &Url {
        &self.base
    }

    /// `/api/v0/<segments>` with every segment escaped.
    pub fn url(&self, segments: &[&str], query: &[(&str, String)]) -> Url {
        let mut u = self.base.clone();
        {
            let mut p = u
                .path_segments_mut()
                .expect("the API address is http(s) and has a path");
            p.pop_if_empty().extend(["api", "v0"]).extend(segments);
        }
        if !query.is_empty() {
            u.query_pairs_mut().extend_pairs(query);
        }
        u
    }

    /// WebSocket address of the event stream.
    pub fn ws_url(&self) -> CoreResult<Url> {
        let mut u = self.url(&["ws"], &[]);
        let scheme = if u.scheme() == "https" { "wss" } else { "ws" };
        u.set_scheme(scheme)
            .map_err(|_| CoreError::new(CoreErrorKind::InvalidUrl, "ws"))?;
        Ok(u)
    }

    pub async fn get<T: DeserializeOwned>(
        &self,
        segments: &[&str],
        query: &[(&str, String)],
    ) -> CoreResult<T> {
        Http::shared()
            .get_json(self.url(segments, query), Some(&self.token))
            .await
    }

    /// The same for an answer that may take as long as a file.
    pub async fn get_large<T: DeserializeOwned>(&self, segments: &[&str]) -> CoreResult<T> {
        let url = self.url(segments, &[]);
        let body = Http::shared().download(url.clone(), &self.token).await?;
        parse(&url, &body)
    }

    /// A request outside the client API (for example `api/info`), without a token.
    pub async fn get_root<T: DeserializeOwned>(&self, path: &str) -> CoreResult<T> {
        let url = self
            .base()
            .join(path)
            .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
        Http::shared().get_json(url, None).await
    }

    pub async fn send<B: Serialize, T: DeserializeOwned>(
        &self,
        method: Method,
        segments: &[&str],
        body: &B,
    ) -> CoreResult<T> {
        Http::shared()
            .json(method, self.url(segments, &[]), Some(&self.token), body)
            .await
    }

    /// A request whose answer is not needed.
    pub async fn call<B: Serialize>(
        &self,
        method: Method,
        segments: &[&str],
        body: Option<&B>,
    ) -> CoreResult<()> {
        Http::shared()
            .call(method, self.url(segments, &[]), Some(&self.token), body)
            .await
    }

    pub async fn upload<T: DeserializeOwned>(
        &self,
        segments: &[&str],
        data: Vec<u8>,
    ) -> CoreResult<T> {
        Http::shared()
            .upload(self.url(segments, &[]), &self.token, data)
            .await
    }

    pub async fn download(&self, segments: &[&str]) -> CoreResult<Vec<u8>> {
        Http::shared()
            .download(self.url(segments, &[]), &self.token)
            .await
            .map(|b| b.to_vec())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn segments_are_escaped() {
        let api = ApiClient::new("https://a.org/", "t").expect("api");
        let u = api.url(
            &["rooms", "!r1@a.org", "send", "x/y"],
            &[("before", "5".into())],
        );
        assert_eq!(
            u.as_str(),
            "https://a.org/api/v0/rooms/!r1@a.org/send/x%2Fy?before=5"
        );
        assert_eq!(api.ws_url().expect("ws").as_str(), "wss://a.org/api/v0/ws");
    }
}
