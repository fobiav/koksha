//! Network. The only place where HTTP requests, WebSocket and SSH are created.
//!
//! Timeouts, User-Agent, TLS and parsing of server errors (format `koksha_proto::ApiError`) are set
//! up here once.

mod api;
mod dial;
mod http;
pub mod ssh;

pub use api::ApiClient;
pub use dial::dial;
pub use http::{Http, normalize_server_url, tls_config};
pub use reqwest::Method;
