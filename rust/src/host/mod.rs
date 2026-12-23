//! The server on this computer (spec 10 of the server): the same `koksha-server` running inside the
//! app. Settings are `KOKSHA_…` pairs from the shared schema `koksha_deploy::params`, there are no
//! own ones.

use std::net::{IpAddr, Ipv4Addr, SocketAddr, UdpSocket};
use std::path::PathBuf;
use std::sync::{Arc, Mutex};

use koksha_deploy::params;
use koksha_server::config::Config;
use koksha_server::run::{self, Running};

use koksha_proto::ServerInfo;
use tokio::sync::Notify;

use crate::client::runtime;
use crate::crypto::random_id;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{Http, normalize_server_url};

/// Default port.
pub const DEFAULT_PORT: u16 = 3000;

/// What the person chose. The domain is chosen once: addresses depend on it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HostSettings {
    /// Server data folder (`<app data>/host`).
    pub data_dir: String,
    /// Server name.
    pub name: String,
    /// Domain in addresses (`name@domain`).
    pub domain: String,
    pub port: u16,
    /// Invite code. Empty: make up a new one.
    pub invite: String,
    /// Relay address (mode `relay`, spec 10 §10.4) or `None` for the own network only.
    pub relay: Option<String>,
}

/// A running server.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HostInfo {
    /// Address for connecting: through the relay (`https://pc-….relay`) or in the own network
    /// (`http://192.168.1.5:3000`).
    pub url: String,
    /// Address in the own network (from this computer and devices nearby).
    pub lan_url: String,
    /// Works through a relay (available from the internet, federation on).
    pub relayed: bool,
    /// Direct address if the router forwarded the port (spec 10 §10.3); then other servers connect
    /// directly, not through the relay.
    pub direct: Option<String>,
    pub domain: String,
    pub invite: String,
    /// Invite link (`https://…/join#invite=…`).
    pub invite_link: String,
}

static RUNNING: Mutex<Option<(Running, HostInfo)>> = Mutex::new(None);

fn running() -> std::sync::MutexGuard<'static, Option<(Running, HostInfo)>> {
    RUNNING.lock().unwrap_or_else(|e| e.into_inner())
}

/// A new invite code.
pub fn new_invite() -> String {
    random_id()
}

/// Address of this computer in the local network (by the outgoing route; no packets are sent).
pub fn lan_ip() -> IpAddr {
    UdpSocket::bind((Ipv4Addr::UNSPECIFIED, 0))
        .and_then(|s| {
            s.connect((Ipv4Addr::new(192, 0, 2, 1), 9))?;
            s.local_addr()
        })
        .map(|a| a.ip())
        .unwrap_or(IpAddr::V4(Ipv4Addr::LOCALHOST))
}

/// Invite link (spec 10 §10.5): an ordinary `https://…/join#invite=…`, it opens in any messenger;
/// the server page leads to the app.
pub fn invite_link(url: &str, invite: &str) -> String {
    let enc = url::form_urlencoded::byte_serialize(invite.as_bytes()).collect::<String>();
    format!("{}/join#invite={enc}", url.trim_end_matches('/'))
}

/// Domain of a server behind a relay: `pc-<server key hash>.<relay domain>`. The key is created in
/// the data folder if missing; the relay domain comes from its `/api/info`.
pub async fn relay_domain(data_dir: &str, relay: &str) -> CoreResult<String> {
    let base = normalize_server_url(relay)?;
    let info_url = base
        .join("api/info")
        .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
    let info: ServerInfo = Http::shared().get_json(info_url, None).await?;
    let relay_domain = info
        .relay
        .map(|r| r.domain)
        .ok_or_else(|| CoreError::new(CoreErrorKind::NotRelay, relay.to_owned()))?;
    std::fs::create_dir_all(data_dir)
        .map_err(|e| CoreError::new(CoreErrorKind::Io, e.to_string()))?;
    koksha_server::relay::host_domain(std::path::Path::new(data_dir), &relay_domain)
        .map_err(|e| CoreError::new(CoreErrorKind::Host, e.to_string()))
}

/// Server settings by the `params` schema: mode `local` (own network, no federation) or `relay`
/// (through a relay, federation on).
fn config(s: &HostSettings, url: &str) -> CoreResult<Config> {
    let relayed = s.relay.is_some();
    let on_off = |on: bool| if on { "on" } else { "off" }.to_owned();
    let pairs = [
        (params::DATA_DIR, s.data_dir.clone()),
        (
            params::BIND,
            SocketAddr::from((Ipv4Addr::UNSPECIFIED, s.port)).to_string(),
        ),
        (params::SERVER_NAME, s.name.clone()),
        (params::DOMAIN, s.domain.clone()),
        (params::PUBLIC_URL, url.to_owned()),
        (params::REGISTRATION, "invite".to_owned()),
        (params::INVITE_CODE, s.invite.clone()),
        (params::FEDERATION, on_off(relayed)),
        (params::MIRRORS, on_off(relayed)),
        (params::RELAY_VIA, s.relay.clone().unwrap_or_default()),
        (params::DIRECT, on_off(relayed)),
    ];
    Config::from_lookup(|k| {
        pairs
            .iter()
            .find(|(p, _)| p.env == k)
            .map(|(_, v)| v.clone())
    })
    .map_err(|e| CoreError::new(CoreErrorKind::Host, e.to_string()))
}

/// Start the server (if already running, return its information).
pub async fn start(mut s: HostSettings) -> CoreResult<HostInfo> {
    if let Some((_, info)) = running().as_ref() {
        return Ok(info.clone());
    }
    if s.invite.trim().is_empty() {
        s.invite = new_invite();
    }
    s.domain = s.domain.trim().to_ascii_lowercase();
    s.relay = s
        .relay
        .map(|r| r.trim().trim_end_matches('/').to_owned())
        .filter(|r| !r.is_empty());
    let lan_url = format!("http://{}:{}", lan_ip(), s.port);
    let url = match &s.relay {
        Some(_) => format!("https://{}", s.domain),
        None => lan_url.clone(),
    };
    let config = config(&s, &url)?;
    std::fs::create_dir_all(PathBuf::from(&s.data_dir))
        .map_err(|e| CoreError::new(CoreErrorKind::Io, e.to_string()))?;
    let config_again = config.clone();
    // The server lives on the core's runtime, not on the calling thread.
    let started = runtime()
        .spawn(run::start(config))
        .await
        .map_err(|e| CoreError::new(CoreErrorKind::Host, e.to_string()))?
        .map_err(|e| CoreError::new(CoreErrorKind::Host, e.to_string()))?;
    let info = HostInfo {
        invite_link: invite_link(&url, &s.invite),
        url,
        lan_url,
        relayed: s.relay.is_some(),
        direct: None,
        domain: s.domain,
        invite: s.invite,
    };
    let mut slot = running();
    if let Some((_, info)) = slot.as_ref() {
        // Started twice at the same time: stop the second one.
        let info = info.clone();
        drop(slot);
        runtime().spawn(started.stop());
        return Ok(info);
    }
    let restart = started.state.restart.clone();
    *slot = Some((started, info.clone()));
    drop(slot);
    runtime().spawn(restart_on_request(restart, config_again));
    Ok(info)
}

/// Settings saved in the admin panel are applied by starting the server again.
async fn restart_on_request(mut restart: Arc<Notify>, config: Config) {
    loop {
        restart.notified().await;
        // Stopped or replaced meanwhile — nothing to restart.
        let taken = {
            let mut slot = running();
            match slot.as_ref() {
                Some((r, _)) if Arc::ptr_eq(&r.state.restart, &restart) => slot.take(),
                _ => None,
            }
        };
        let Some((old, info)) = taken else { return };
        old.stop().await;
        let Ok(started) = run::start(config.clone()).await else {
            return;
        };
        restart = started.state.restart.clone();
        *running() = Some((started, info));
    }
}

/// Stop the server if it is running.
pub async fn stop() {
    let taken = running().take();
    if let Some((r, _)) = taken {
        let _ = runtime().spawn(r.stop()).await;
    }
}

/// Information about the running server or `None`.
pub fn status() -> Option<HostInfo> {
    running().as_ref().map(|(r, i)| HostInfo {
        direct: r.state.direct.get(),
        invite: r.state.config.invite_code.clone().unwrap_or_default(),
        invite_link: invite_link(
            &i.url,
            r.state.config.invite_code.as_deref().unwrap_or_default(),
        ),
        ..i.clone()
    })
}
