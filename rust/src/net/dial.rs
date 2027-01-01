//! A TCP connection to a host that has several addresses.

use std::future::Future;
use std::net::SocketAddr;
use std::time::Duration;

use futures_util::StreamExt;
use futures_util::stream::FuturesUnordered;
use tokio::net::TcpStream;
use url::Url;

use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// An address gets this much time before the next one is tried beside it.
const HEAD_START: Duration = Duration::from_millis(300);

/// Connects to the host of a URL. A phone often has an IPv6 address that leads nowhere: waiting for
/// one address at a time would take the whole time given to the connection.
pub async fn dial(url: &Url) -> CoreResult<TcpStream> {
    let failed = |e: String| CoreError::new(CoreErrorKind::Network, e);
    let host = url
        .host_str()
        .ok_or_else(|| failed("no host".into()))?
        .trim_matches(['[', ']']);
    let port = url.port_or_known_default().unwrap_or(443);
    let found = tokio::net::lookup_host((host, port))
        .await
        .map_err(|e| failed(e.to_string()))?;
    let tcp = first(in_turns(found.collect()), TcpStream::connect)
        .await
        .map_err(|e| failed(e.to_string()))?;
    tcp.set_nodelay(true).ok();
    Ok(tcp)
}

/// IPv6 and IPv4 take turns, beginning with the kind the system put first.
fn in_turns(found: Vec<SocketAddr>) -> Vec<SocketAddr> {
    let Some(begin) = found.first().map(SocketAddr::is_ipv6) else {
        return found;
    };
    let (mut one, mut other): (Vec<_>, Vec<_>) =
        found.into_iter().partition(|a| a.is_ipv6() == begin);
    one.reverse();
    other.reverse();
    let mut out = Vec::new();
    while !(one.is_empty() && other.is_empty()) {
        out.extend(one.pop());
        out.extend(other.pop());
    }
    out
}

/// The first address that answers.
async fn first<T, F>(
    addresses: Vec<SocketAddr>,
    connect: impl Fn(SocketAddr) -> F,
) -> std::io::Result<T>
where
    F: Future<Output = std::io::Result<T>>,
{
    let mut left = addresses.into_iter();
    let mut trying = FuturesUnordered::new();
    let mut error = std::io::Error::other("the host has no address");
    loop {
        if let Some(address) = left.next() {
            trying.push(connect(address));
        } else if trying.is_empty() {
            return Err(error);
        }
        let wait = async {
            if left.len() == 0 {
                std::future::pending::<()>().await;
            }
            tokio::time::sleep(HEAD_START).await;
        };
        tokio::select! {
            Some(done) = trying.next() => match done {
                Ok(connection) => return Ok(connection),
                Err(e) => error = e,
            },
            () = wait => {}
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn address(s: &str) -> SocketAddr {
        s.parse().expect("address")
    }

    #[test]
    fn kinds_take_turns() {
        let (a6, b6) = (address("[2001:db8::1]:1"), address("[2001:db8::2]:1"));
        let a4 = address("192.0.2.1:1");
        assert_eq!(in_turns(vec![a6, b6, a4]), [a6, a4, b6]);
        assert_eq!(in_turns(vec![a4, a6]), [a4, a6]);
        assert!(in_turns(Vec::new()).is_empty());
    }

    #[tokio::test]
    async fn an_address_that_leads_nowhere_does_not_hold_the_others() {
        let (dead, refused, good) = (
            address("[2001:db8::1]:1"),
            address("192.0.2.1:1"),
            address("192.0.2.2:1"),
        );
        let connect = |a: SocketAddr| async move {
            if a == dead {
                std::future::pending::<()>().await;
            }
            if a == refused {
                return Err(std::io::Error::other("refused"));
            }
            Ok(a)
        };
        let got = tokio::time::timeout(
            Duration::from_secs(5),
            first(vec![dead, refused, good], connect),
        );
        assert_eq!(got.await.expect("in time").expect("connected"), good);
        let e = first(vec![refused], connect).await.expect_err("refused");
        assert_eq!(e.to_string(), "refused");
        assert!(first(Vec::new(), connect).await.is_err());
    }
}
