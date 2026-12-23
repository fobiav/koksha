//! The server on this computer through a relay: a domain from the key, the tunnel opens.

use std::time::Duration;

use koksha_core::host::{self, HostSettings};
use koksha_server::config::{Config, RelayConfig};
use koksha_server::run;
use tokio::io::{AsyncReadExt, AsyncWriteExt};

async fn status(addr: std::net::SocketAddr, host: &str, path: &str) -> (u16, String) {
    let mut s = tokio::net::TcpStream::connect(addr).await.expect("connect");
    s.write_all(format!("GET {path} HTTP/1.0\r\nHost: {host}\r\n\r\n").as_bytes())
        .await
        .expect("write");
    let mut out = String::new();
    s.read_to_string(&mut out).await.expect("read");
    let code = out
        .split_whitespace()
        .nth(1)
        .and_then(|c| c.parse().ok())
        .unwrap_or(0);
    (code, out)
}

fn free_port() -> u16 {
    std::net::TcpListener::bind("127.0.0.1:0")
        .and_then(|l| l.local_addr())
        .map(|a| a.port())
        .expect("port")
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn host_behind_relay() {
    let tmp = std::env::temp_dir().join(format!("koksha-host-relay-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&tmp);
    let mut rc = Config::for_tests(tmp.join("relay"));
    rc.bind = "127.0.0.1:0".parse().expect("addr");
    rc.domain = "relay.test".into();
    rc.relay = Some(RelayConfig {
        domain: "relay.test".into(),
        max: 5,
    });
    let relay = run::start(rc).await.expect("relay");
    let relay_url = format!("http://{}", relay.addr);

    // An ordinary server is not a relay.
    let data = tmp.join("host").display().to_string();
    let mut plain = Config::for_tests(tmp.join("plain"));
    plain.bind = "127.0.0.1:0".parse().expect("addr");
    let plain = run::start(plain).await.expect("plain");
    let e = host::relay_domain(&data, &format!("http://{}", plain.addr))
        .await
        .expect_err("not relay");
    assert_eq!(e.kind, koksha_core::error::CoreErrorKind::NotRelay);

    let domain = host::relay_domain(&data, &relay_url).await.expect("domain");
    assert!(domain.starts_with("pc-") && domain.ends_with(".relay.test"));
    // The server key already exists: the domain does not change.
    assert_eq!(
        host::relay_domain(&data, &relay_url).await.expect("again"),
        domain
    );

    let info = host::start(HostSettings {
        data_dir: data,
        name: "Home".into(),
        domain: domain.clone(),
        port: free_port(),
        invite: String::new(),
        relay: Some(format!("{relay_url}/")),
    })
    .await
    .expect("start");
    assert!(info.relayed);
    assert_eq!(info.url, format!("https://{domain}"));
    assert!(info.lan_url.starts_with("http://"));

    let allowed = format!("/relay/v0/allowed?domain={domain}");
    let mut open = false;
    for _ in 0..100 {
        if status(relay.addr, "relay.test", &allowed).await.0 == 200 {
            open = true;
            break;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    assert!(open, "the tunnel did not open");
    let (code, body) = status(relay.addr, &domain, "/api/info").await;
    assert_eq!(code, 200, "{body}");
    assert!(body.contains("Home"));

    host::stop().await;
    plain.stop().await;
    relay.stop().await;
    let _ = std::fs::remove_dir_all(tmp);
}
