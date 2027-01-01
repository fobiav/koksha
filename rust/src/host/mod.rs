//! Servers on this computer (spec 10 of the server): the same `koksha-server` running inside the app,
//! any number of them, each with its own data folder, which is also its name here. Settings are `KOKSHA_…` pairs from the shared schema `koksha_deploy::params`, there are no
//! own ones.

use std::collections::BTreeMap;
use std::io::ErrorKind;
use std::net::{IpAddr, Ipv4Addr, SocketAddr, TcpListener, UdpSocket};
use std::path::Path;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use koksha_deploy::params;
use koksha_server::config::Config;
use koksha_server::run::{self, RunError, Running};

use koksha_proto::ServerInfo;
use tokio::sync::Notify;

use crate::client::runtime;
use crate::crypto::random_id;
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{Http, normalize_server_url};

/// The first port to try when the person named none.
const FIRST_PORT: u16 = 3000;
/// How many ports after it are tried before the system picks any.
const PORTS: u16 = 20;
/// Windows lets a file be deleted only after the last request lets it go.
const DELETE_TRIES: u32 = 20;
const DELETE_PAUSE: Duration = Duration::from_millis(250);

/// What the person chose. The domain is chosen once: addresses depend on it.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HostSettings {
    /// Server data folder, its own for every server.
    pub data_dir: String,
    /// Server name.
    pub name: String,
    /// Domain in addresses (`name@domain`).
    pub domain: String,
    /// `None`: a free one. The chosen one is in [`HostInfo::port`].
    pub port: Option<u16>,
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
    pub port: u16,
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

/// Running servers by their data folders.
type Hosts = BTreeMap<String, (Running, HostInfo)>;

static RUNNING: Mutex<Hosts> = Mutex::new(BTreeMap::new());

fn running() -> std::sync::MutexGuard<'static, Hosts> {
    RUNNING.lock().unwrap_or_else(|e| e.into_inner())
}

/// A new invite code.
pub fn new_invite() -> String {
    random_id()
}

fn any_address(port: u16) -> SocketAddr {
    SocketAddr::from((Ipv4Addr::UNSPECIFIED, port))
}

/// A port nobody listens on. Windows also keeps ranges of ports for itself, and those cannot be
/// taken even by an administrator.
fn free_port() -> CoreResult<u16> {
    (FIRST_PORT..FIRST_PORT + PORTS)
        .chain([0])
        .find_map(|port| TcpListener::bind(any_address(port)).ok()?.local_addr().ok())
        .map(|a| a.port())
        .ok_or_else(|| CoreError::new(CoreErrorKind::Host, "no free port"))
}

fn not_started(e: RunError) -> CoreError {
    match e {
        RunError::Bind { addr, source }
            if matches!(
                source.kind(),
                ErrorKind::AddrInUse | ErrorKind::PermissionDenied
            ) =>
        {
            CoreError::new(CoreErrorKind::PortTaken, addr.port().to_string())
        }
        e => CoreError::new(CoreErrorKind::Host, e.to_string()),
    }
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
fn config(s: &HostSettings, port: u16, url: &str) -> CoreResult<Config> {
    let relayed = s.relay.is_some();
    let on_off = |on: bool| if on { "on" } else { "off" }.to_owned();
    let pairs = [
        (params::DATA_DIR, s.data_dir.clone()),
        (params::BIND, any_address(port).to_string()),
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

/// Start a server (if already running, return its information).
pub async fn start(mut s: HostSettings) -> CoreResult<HostInfo> {
    if let Some((_, info)) = running().get(&s.data_dir) {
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
    let port = match s.port {
        Some(port) => port,
        None => free_port()?,
    };
    let lan_url = format!("http://{}:{port}", lan_ip());
    let url = match &s.relay {
        Some(_) => format!("https://{}", s.domain),
        None => lan_url.clone(),
    };
    let config = config(&s, port, &url)?;
    let config_again = config.clone();
    // The server lives on the core's runtime, not on the calling thread.
    let started = runtime()
        .spawn(run::start(config))
        .await
        .map_err(|e| CoreError::new(CoreErrorKind::Host, e.to_string()))?
        .map_err(not_started)?;
    let info = HostInfo {
        invite_link: invite_link(&url, &s.invite),
        url,
        lan_url,
        port,
        relayed: s.relay.is_some(),
        direct: None,
        domain: s.domain,
        invite: s.invite,
    };
    let restart = started.state.restart.clone();
    let twice = {
        let mut hosts = running();
        match hosts.get(&s.data_dir) {
            // Started twice at the same time: the second one stops.
            Some((_, first)) => Some((started, first.clone())),
            None => {
                hosts.insert(s.data_dir.clone(), (started, info.clone()));
                None
            }
        }
    };
    if let Some((second, first)) = twice {
        runtime().spawn(second.stop());
        return Ok(first);
    }
    runtime().spawn(restart_on_request(s.data_dir, restart, config_again));
    Ok(info)
}

/// Settings saved in the admin panel are applied by starting the server again.
async fn restart_on_request(data_dir: String, mut restart: Arc<Notify>, config: Config) {
    loop {
        restart.notified().await;
        // Stopped or replaced meanwhile — nothing to restart.
        let taken = {
            let mut hosts = running();
            match hosts.get(&data_dir) {
                Some((r, _)) if Arc::ptr_eq(&r.state.restart, &restart) => hosts.remove(&data_dir),
                _ => None,
            }
        };
        let Some((old, info)) = taken else { return };
        old.stop().await;
        let Ok(started) = run::start(config.clone()).await else {
            return;
        };
        restart = started.state.restart.clone();
        running().insert(data_dir.clone(), (started, info));
    }
}

/// Stop the server if it is running.
pub async fn stop(data_dir: &str) {
    let taken = running().remove(data_dir);
    if let Some((r, _)) = taken {
        let _ = runtime().spawn(r.stop()).await;
    }
}

/// Stop the server and delete everything it has: accounts, messages, files and its key.
pub async fn delete(data_dir: &str) -> CoreResult<()> {
    stop(data_dir).await;
    let dir = Path::new(data_dir);
    // Only a folder of a server.
    if !dir.join("koksha.db").exists() {
        return Ok(());
    }
    let mut tries = 0;
    loop {
        match std::fs::remove_dir_all(dir) {
            Ok(()) => return Ok(()),
            Err(e) if e.kind() == ErrorKind::NotFound => return Ok(()),
            Err(e) if tries == DELETE_TRIES => {
                return Err(CoreError::new(CoreErrorKind::Io, e.to_string()));
            }
            Err(_) => {
                tries += 1;
                tokio::time::sleep(DELETE_PAUSE).await;
            }
        }
    }
}

/// Information about a running server or `None`.
pub fn status(data_dir: &str) -> Option<HostInfo> {
    running().get(data_dir).map(|(r, i)| HostInfo {
        direct: r.state.direct.get(),
        invite: r.state.config.invite_code.clone().unwrap_or_default(),
        invite_link: invite_link(
            &i.url,
            r.state.config.invite_code.as_deref().unwrap_or_default(),
        ),
        ..i.clone()
    })
}
