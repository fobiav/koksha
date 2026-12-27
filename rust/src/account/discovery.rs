//! Server discovery: `/.well-known/koksha` (spec 02 §2.1), choosing a server for sign-up from
//! seeds, signed lists and `peers` (spec 02 §2.4, 10 §10.6).

use std::future::Future;
use std::time::{Duration, Instant};

use futures_util::future::join_all;
use koksha_proto::directory::{DIRECTORY_PATH, Directory};
use koksha_proto::discovery::{RegistrationMode, WellKnown};
use koksha_proto::federation::{Peer, PeersResponse};
use koksha_proto::{PROTOCOL_VERSION, SOFTWARE_NAME};

use super::types::{InviteLink, ServerChoice, SpaceCode};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::{Http, normalize_server_url};
use crate::store::now_ms;

/// Seeds: choosing a sign-up server starts from them (spec 10 §10.6).
pub const SEED_SERVERS: &[&str] = &["main.koksha.space", "amster.koksha.space"];

/// Parse an invite link: `koksha://join?server=…&invite=…` or `https://<server>/join#invite=…`.
/// `None` if it is not a link.
pub fn parse_invite(text: &str) -> Option<InviteLink> {
    let url = url::Url::parse(text.trim()).ok()?;
    let pair = |s: Option<&str>, key: &str| {
        url::form_urlencoded::parse(s.unwrap_or_default().as_bytes())
            .find(|(k, _)| k == key)
            .map(|(_, v)| v.into_owned())
    };
    let (server, invite, params) = match url.scheme() {
        "koksha" if url.host_str() == Some("join") || url.path().trim_matches('/') == "join" => (
            pair(url.query(), "server")?,
            pair(url.query(), "invite").unwrap_or_default(),
            url.query(),
        ),
        "http" | "https" if url.path().trim_end_matches('/') == "/join" => {
            let mut base = url.clone();
            base.set_path("");
            base.set_query(None);
            base.set_fragment(None);
            (
                base.as_str().trim_end_matches('/').to_owned(),
                pair(url.fragment(), "invite").unwrap_or_default(),
                url.fragment(),
            )
        }
        _ => return None,
    };
    let space = match (pair(params, "space"), pair(params, "code")) {
        (Some(space), Some(code)) if !space.is_empty() && !code.is_empty() => Some(SpaceCode {
            name: pair(params, "name").filter(|n| !n.trim().is_empty()),
            space,
            code,
            history: pair(params, "history").filter(|h| !h.is_empty()),
        }),
        _ => None,
    };
    Some(InviteLink {
        server,
        invite,
        space,
        from: pair(params, "from").filter(|f| f.contains('@')),
    })
}

/// Server information by domain or address.
pub async fn resolve_server(input: &str) -> CoreResult<ServerChoice> {
    let base = normalize_server_url(input)?;
    let url = base
        .join(".well-known/koksha")
        .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
    let wk: WellKnown = Http::shared().get_json(url, None).await?;
    check_well_known(wk)
}

/// Whether it is the right server and the protocol is compatible.
fn check_well_known(wk: WellKnown) -> CoreResult<ServerChoice> {
    if wk.software != SOFTWARE_NAME {
        return Err(CoreError::new(
            CoreErrorKind::NotKoksha,
            format!("software = {}", wk.software),
        ));
    }
    if wk.protocol != PROTOCOL_VERSION {
        return Err(CoreError::new(
            CoreErrorKind::Incompatible,
            format!("server protocol {}, client {PROTOCOL_VERSION}", wk.protocol),
        ));
    }
    Ok(ServerChoice {
        api_url: normalize_server_url(&wk.api)?.to_string(),
        domain: wk.domain,
        registration: wk.registration,
    })
}

/// Keys of server list publishers the client always trusts (spec 02 §2.4). The key of a seed from
/// its `.well-known` works without this list.
pub const DIRECTORY_KEYS: &[&str] = &[];

/// How many servers to check when choosing.
const MAX_CANDIDATES: usize = 16;
/// How long to wait for one server.
const PROBE_TIMEOUT: Duration = Duration::from_secs(4);

/// Network for choosing a server; a fake in tests.
pub(crate) trait Discovery {
    /// A server's `.well-known` and the response time.
    fn well_known(
        &self,
        host: &str,
    ) -> impl Future<Output = CoreResult<(WellKnown, Duration)>> + Send;
    /// The signed server list of a seed, if it publishes one.
    fn directory(&self, api: &str) -> impl Future<Output = Option<Directory>> + Send;
    /// `peers` of a seed.
    fn peers(&self, api: &str) -> impl Future<Output = Vec<Peer>> + Send;
}

struct Live;

impl Discovery for Live {
    async fn well_known(&self, host: &str) -> CoreResult<(WellKnown, Duration)> {
        let started = Instant::now();
        let base = normalize_server_url(host)?;
        let url = base
            .join(".well-known/koksha")
            .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
        let wk = tokio::time::timeout(PROBE_TIMEOUT, Http::shared().get_json(url, None))
            .await
            .map_err(|_| {
                CoreError::new(CoreErrorKind::Network, format!("{host}: no response"))
            })??;
        Ok((wk, started.elapsed()))
    }

    async fn directory(&self, api: &str) -> Option<Directory> {
        let url = normalize_server_url(api)
            .ok()?
            .join(DIRECTORY_PATH.trim_start_matches('/'))
            .ok()?;
        tokio::time::timeout(PROBE_TIMEOUT, Http::shared().get_json(url, None))
            .await
            .ok()?
            .ok()
    }

    async fn peers(&self, api: &str) -> Vec<Peer> {
        let Some(url) = normalize_server_url(api)
            .ok()
            .and_then(|u| u.join("federation/v0/peers").ok())
        else {
            return Vec::new();
        };
        match tokio::time::timeout(
            PROBE_TIMEOUT,
            Http::shared().get_json::<PeersResponse>(url, None),
        )
        .await
        {
            Ok(Ok(p)) => p.peers,
            _ => Vec::new(),
        }
    }
}

/// A candidate: a domain and the key it must have (from a signed list).
#[derive(Debug, Clone, PartialEq)]
struct Candidate {
    host: String,
    key: Option<String>,
}

/// A candidate that responded.
#[derive(Debug, Clone)]
struct Probe {
    choice: ServerChoice,
    latency: Duration,
}

/// A server for sign-up (spec 10 §10.6): seeds, their signed lists and `peers`; among servers with
/// open sign-up a fast one, at random among almost equally fast. If none are open, the first that
/// responded and is not closed.
pub async fn pick_server(seeds: &[&str]) -> CoreResult<ServerChoice> {
    let mut b = [0u8; 4];
    let _ = getrandom::fill(&mut b);
    pick_with(&Live, seeds, u32::from_le_bytes(b) as usize, now_ms()).await
}

pub(crate) async fn pick_with<D: Discovery + Sync>(
    net: &D,
    seeds: &[&str],
    random: usize,
    now: i64,
) -> CoreResult<ServerChoice> {
    if seeds.is_empty() {
        return Err(CoreError::new(CoreErrorKind::NoServer, "the list is empty"));
    }
    let candidates = gather(net, seeds, now).await;
    let probes = join_all(candidates.iter().map(|c| probe(net, c))).await;
    let mut last = None;
    let mut ok = Vec::new();
    for p in probes {
        match p {
            Ok(p) => ok.push(p),
            Err(e) => last = Some(e),
        }
    }
    if !ok.is_empty() {
        last = Some(CoreError::new(
            CoreErrorKind::RegistrationClosed,
            ok[0].choice.domain.clone(),
        ));
    }
    choose(ok, random).ok_or_else(|| {
        last.unwrap_or_else(|| CoreError::new(CoreErrorKind::NoServer, "no response"))
    })
}

/// Seeds, then servers from their signed lists (with keys), then their `peers`.
async fn gather<D: Discovery + Sync>(net: &D, seeds: &[&str], now: i64) -> Vec<Candidate> {
    let lists = join_all(seeds.iter().map(|seed| async move {
        let Ok((wk, _)) = net.well_known(seed).await else {
            return (Vec::new(), Vec::new());
        };
        let mut trusted: Vec<&str> = DIRECTORY_KEYS.to_vec();
        trusted.push(&wk.server_key);
        let listed = match net.directory(&wk.api).await {
            Some(d) if d.publisher == wk.domain && d.verify(&trusted, now).is_ok() => d
                .servers
                .into_iter()
                .filter(|e| e.registration == RegistrationMode::Open)
                .map(|e| Candidate {
                    host: e.domain,
                    key: Some(e.server_key),
                })
                .collect(),
            _ => Vec::new(),
        };
        let peers = net
            .peers(&wk.api)
            .await
            .into_iter()
            .filter(|p| p.registration == RegistrationMode::Open)
            .map(|p| Candidate {
                host: p.domain,
                key: None,
            })
            .collect();
        (listed, peers)
    }))
    .await;
    let mut out: Vec<Candidate> = seeds
        .iter()
        .map(|s| Candidate {
            host: (*s).to_owned(),
            key: None,
        })
        .collect();
    let (listed, peers): (Vec<_>, Vec<_>) = lists.into_iter().unzip();
    for c in listed
        .into_iter()
        .flatten()
        .chain(peers.into_iter().flatten())
    {
        if out.len() >= MAX_CANDIDATES {
            break;
        }
        if !out.iter().any(|o| o.host.eq_ignore_ascii_case(&c.host)) {
            out.push(c);
        }
    }
    out
}

async fn probe<D: Discovery + Sync>(net: &D, c: &Candidate) -> CoreResult<Probe> {
    let (wk, latency) = net.well_known(&c.host).await?;
    if let Some(key) = &c.key
        && *key != wk.server_key
    {
        return Err(CoreError::new(
            CoreErrorKind::NotKoksha,
            format!("{}: the key does not match the list", c.host),
        ));
    }
    Ok(Probe {
        choice: check_well_known(wk)?,
        latency,
    })
}

/// A fast open server; among those at most one and a half times slower than the best (plus 50 ms)
/// chosen by `random`, so people spread over servers.
fn choose(probes: Vec<Probe>, random: usize) -> Option<ServerChoice> {
    let open: Vec<&Probe> = probes
        .iter()
        .filter(|p| p.choice.registration == RegistrationMode::Open)
        .collect();
    if let Some(best) = open.iter().map(|p| p.latency).min() {
        let limit = best + best / 2 + Duration::from_millis(50);
        let near: Vec<&&Probe> = open.iter().filter(|p| p.latency <= limit).collect();
        return Some(near[random % near.len()].choice.clone());
    }
    probes
        .into_iter()
        .find(|p| p.choice.registration != RegistrationMode::Closed)
        .map(|p| p.choice)
}

#[cfg(test)]
mod tests {
    use std::collections::HashMap;

    use ed25519_dalek::SigningKey;
    use koksha_proto::directory::DirectoryEntry;
    use koksha_proto::encoding::format_ed25519;
    use koksha_proto::{PROTOCOL_VERSION, SOFTWARE_NAME};

    use super::*;

    const NOW: i64 = 1_000_000;

    fn key(seed: u8) -> SigningKey {
        SigningKey::from_bytes(&[seed; 32])
    }

    fn pubkey(seed: u8) -> String {
        format_ed25519(&key(seed).verifying_key())
    }

    #[derive(Default)]
    struct Fake {
        /// host → (key, sign-up, delay in ms)
        servers: HashMap<String, (String, RegistrationMode, u64)>,
        directories: HashMap<String, Directory>,
        peers: HashMap<String, Vec<Peer>>,
    }

    impl Fake {
        fn server(mut self, host: &str, seed: u8, reg: RegistrationMode, ms: u64) -> Self {
            self.servers.insert(host.into(), (pubkey(seed), reg, ms));
            self
        }
    }

    impl Discovery for Fake {
        async fn well_known(&self, host: &str) -> CoreResult<(WellKnown, Duration)> {
            let (k, reg, ms) = self
                .servers
                .get(host)
                .cloned()
                .ok_or_else(|| CoreError::new(CoreErrorKind::Network, host))?;
            Ok((
                WellKnown {
                    offers: Default::default(),
                    api: format!("https://{host}"),
                    domain: host.into(),
                    server_key: k,
                    software: SOFTWARE_NAME.into(),
                    version: "0".into(),
                    protocol: PROTOCOL_VERSION,
                    registration: reg,
                },
                Duration::from_millis(ms),
            ))
        }

        async fn directory(&self, api: &str) -> Option<Directory> {
            self.directories
                .get(api.trim_start_matches("https://"))
                .cloned()
        }

        async fn peers(&self, api: &str) -> Vec<Peer> {
            self.peers
                .get(api.trim_start_matches("https://"))
                .cloned()
                .unwrap_or_default()
        }
    }

    fn entry(domain: &str, seed: u8) -> DirectoryEntry {
        DirectoryEntry {
            domain: domain.into(),
            server_key: pubkey(seed),
            registration: RegistrationMode::Open,
            checked_at: NOW,
        }
    }

    #[test]
    fn invite_links_both_forms() {
        let l = parse_invite("koksha://join?server=https%3A%2F%2Fpc-a.relay.org&invite=K%26D")
            .expect("link");
        assert_eq!(
            (l.server.as_str(), l.invite.as_str()),
            ("https://pc-a.relay.org", "K&D")
        );
        let l = parse_invite(" https://pc-a.relay.org/join#invite=abc ").expect("link");
        assert_eq!(
            (l.server.as_str(), l.invite.as_str()),
            ("https://pc-a.relay.org", "abc")
        );
        let l = parse_invite("http://192.168.1.5:3000/join#invite=x").expect("link");
        assert_eq!(l.server, "http://192.168.1.5:3000");
        let l = parse_invite("https://koksha.space/join#space=!s%40koksha.space&code=AB")
            .expect("link");
        assert_eq!(
            l.space,
            Some(SpaceCode {
                name: None,
                space: "!s@koksha.space".into(),
                code: "AB".into(),
                history: None,
            })
        );
        let l = parse_invite("koksha://join?server=https%3A%2F%2Fa.org&space=!s%40a.org&code=X")
            .expect("link");
        assert_eq!(l.space.map(|s| s.code), Some("X".into()));
        let l = parse_invite("https://a.org/join#space=!s%40a.org&code=X&history=1.s.a%40a.org")
            .expect("link");
        assert_eq!(l.space.and_then(|s| s.history), Some("1.s.a@a.org".into()));
        assert_eq!(parse_invite("koksha.space"), None);
        assert_eq!(parse_invite("https://koksha.space"), None);
    }

    #[tokio::test]
    async fn signed_list_spreads_people_and_rejects_wrong_keys() {
        let mut net = Fake::default()
            .server("seed.org", 1, RegistrationMode::Open, 300)
            .server("fast.org", 2, RegistrationMode::Open, 40)
            .server("also-fast.org", 3, RegistrationMode::Open, 60)
            .server("spoofed.org", 9, RegistrationMode::Open, 1);
        let d = Directory::signed(
            "seed.org",
            NOW,
            vec![
                entry("fast.org", 2),
                entry("also-fast.org", 3),
                entry("spoofed.org", 4),
            ],
            &key(1),
        )
        .expect("sign");
        net.directories.insert("seed.org".into(), d);
        let a = pick_with(&net, &["seed.org"], 0, NOW).await.expect("ok");
        let b = pick_with(&net, &["seed.org"], 1, NOW).await.expect("ok");
        let mut got = [a.domain, b.domain];
        got.sort();
        // A slow seed is not chosen, a server with a foreign key is skipped.
        assert_eq!(got, ["also-fast.org", "fast.org"]);
    }

    #[tokio::test]
    async fn unsigned_or_foreign_lists_are_ignored_but_peers_count() {
        let mut net = Fake::default()
            .server("seed.org", 1, RegistrationMode::Invite, 10)
            .server("listed.org", 2, RegistrationMode::Open, 10)
            .server("peer.org", 3, RegistrationMode::Open, 20);
        // The list is signed with a key that is not the seed's.
        let d = Directory::signed("seed.org", NOW, vec![entry("listed.org", 2)], &key(7))
            .expect("sign");
        net.directories.insert("seed.org".into(), d);
        net.peers.insert(
            "seed.org".into(),
            vec![Peer {
                domain: "peer.org".into(),
                registration: RegistrationMode::Open,
                users: None,
                seen_at: NOW,
            }],
        );
        let c = pick_with(&net, &["seed.org"], 0, NOW).await.expect("ok");
        assert_eq!(c.domain, "peer.org");
    }

    #[tokio::test]
    async fn falls_back_to_invite_seed_then_errors() {
        let net = Fake::default().server("seed.org", 1, RegistrationMode::Invite, 10);
        let c = pick_with(&net, &["seed.org"], 0, NOW).await.expect("ok");
        assert_eq!(c.registration, RegistrationMode::Invite);
        let net = Fake::default().server("seed.org", 1, RegistrationMode::Closed, 10);
        let e = pick_with(&net, &["seed.org"], 0, NOW)
            .await
            .expect_err("closed");
        assert_eq!(e.kind, CoreErrorKind::RegistrationClosed);
        assert!(
            pick_with(&Fake::default(), &["gone.org"], 0, NOW)
                .await
                .is_err()
        );
    }
}
