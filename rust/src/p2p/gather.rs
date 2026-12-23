//! Own addresses for a connection: one UDP socket per network interface and the external address
//! behind NAT reported by a STUN server (RFC 5389, Binding).

use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::time::Duration;

use tokio::net::UdpSocket;
use tokio::time::{Instant, timeout, timeout_at};

/// Interfaces per connection; extra (virtual) ones only take time.
const MAX_SOCKETS: usize = 8;
const DNS_TIMEOUT: Duration = Duration::from_secs(2);
const STUN_TIMEOUT: Duration = Duration::from_millis(1500);
const STUN_RETRY: Duration = Duration::from_millis(400);
const MAGIC: u32 = 0x2112_A442;

pub(super) struct Local {
    pub socket: UdpSocket,
    pub addr: SocketAddr,
    /// The address under which the socket is seen from outside.
    pub mapped: Option<SocketAddr>,
}

fn usable(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(v) => !v.is_loopback() && !v.is_link_local() && !v.is_unspecified(),
        // fe80:: is useless without an interface number.
        IpAddr::V6(v) => !v.is_loopback() && !v.is_unicast_link_local() && !v.is_unspecified(),
    }
}

fn local_ips() -> Vec<IpAddr> {
    let mut ips: Vec<IpAddr> = netdev::get_interfaces()
        .into_iter()
        .filter(|i| i.is_up())
        .flat_map(|i| i.ip_addrs())
        .filter(|ip| usable(*ip))
        .collect();
    // IPv4 first: there may be many temporary IPv6 addresses.
    ips.sort_by_key(|ip| ip.is_ipv6());
    ips.dedup();
    ips.truncate(MAX_SOCKETS);
    if ips.is_empty() {
        ips.push(Ipv4Addr::LOCALHOST.into());
    }
    ips
}

/// Opens sockets and learns the external addresses. Without an answer from STUN only the addresses
/// of the own network remain.
pub(super) async fn gather(stun: &[String]) -> Vec<Local> {
    let ips = tokio::task::spawn_blocking(local_ips)
        .await
        .unwrap_or_default();
    let servers = resolve(stun).await;
    let tasks = ips.into_iter().map(|ip| {
        let servers = &servers;
        async move {
            let socket = UdpSocket::bind(SocketAddr::new(ip, 0)).await.ok()?;
            let addr = socket.local_addr().ok()?;
            let mapped = external(&socket, servers).await.filter(|m| *m != addr);
            Some(Local {
                socket,
                addr,
                mapped,
            })
        }
    });
    futures_util::future::join_all(tasks)
        .await
        .into_iter()
        .flatten()
        .collect()
}

async fn resolve(stun: &[String]) -> Vec<SocketAddr> {
    let lookups = stun.iter().take(4).map(|host| async move {
        match timeout(DNS_TIMEOUT, tokio::net::lookup_host(host.as_str())).await {
            Ok(Ok(addrs)) => addrs.collect::<Vec<_>>(),
            _ => Vec::new(),
        }
    });
    futures_util::future::join_all(lookups)
        .await
        .into_iter()
        .flatten()
        .collect()
}

/// Asks STUN servers of the same address family and takes the first answer.
async fn external(socket: &UdpSocket, servers: &[SocketAddr]) -> Option<SocketAddr> {
    let v4 = socket.local_addr().ok()?.is_ipv4();
    let servers: Vec<_> = servers.iter().filter(|s| s.is_ipv4() == v4).collect();
    if servers.is_empty() {
        return None;
    }
    let mut id = [0u8; 12];
    getrandom::fill(&mut id).ok()?;
    let request = binding_request(&id);
    let deadline = Instant::now() + STUN_TIMEOUT;
    let mut buf = [0u8; 1500];
    while Instant::now() < deadline {
        for s in &servers {
            let _ = socket.send_to(&request, s).await;
        }
        let retry = (Instant::now() + STUN_RETRY).min(deadline);
        while let Ok(r) = timeout_at(retry, socket.recv_from(&mut buf)).await {
            // A receive error (ICMP from an unreachable server): wait for another answer.
            let Ok((n, from)) = r else { continue };
            if servers.iter().any(|s| **s == from)
                && let Some(addr) = parse_binding(&buf[..n], &id)
            {
                return Some(addr);
            }
        }
    }
    None
}

fn binding_request(id: &[u8; 12]) -> [u8; 20] {
    let mut m = [0u8; 20];
    m[1] = 0x01;
    m[4..8].copy_from_slice(&MAGIC.to_be_bytes());
    m[8..].copy_from_slice(id);
    m
}

/// XOR-MAPPED-ADDRESS from the answer to the request `id`.
fn parse_binding(m: &[u8], id: &[u8; 12]) -> Option<SocketAddr> {
    if m.len() < 20 || m[..2] != [0x01, 0x01] || m[4..8] != MAGIC.to_be_bytes() || m[8..20] != *id {
        return None;
    }
    // An IPv6 address is XORed with the magic number and the request id in a row.
    let mask = &m[4..20];
    let mut attrs = &m[20..];
    while attrs.len() >= 4 {
        let kind = u16::from_be_bytes([attrs[0], attrs[1]]);
        let len = usize::from(u16::from_be_bytes([attrs[2], attrs[3]]));
        let value = attrs.get(4..4 + len)?;
        if kind == 0x0020 && len >= 8 {
            let port = u16::from_be_bytes([value[2] ^ mask[0], value[3] ^ mask[1]]);
            let ip: Vec<u8> = value[4..].iter().zip(mask).map(|(a, b)| a ^ b).collect();
            let ip = match value[1] {
                1 => IpAddr::from(<[u8; 4]>::try_from(ip.get(..4)?).ok()?),
                2 => IpAddr::from(<[u8; 16]>::try_from(ip.get(..16)?).ok()?),
                _ => return None,
            };
            return Some(SocketAddr::new(ip, port));
        }
        attrs = attrs.get(4 + len.next_multiple_of(4)..)?;
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_mapped_address() {
        // Address and id from the example of RFC 5769 §2.2.
        let id = [
            0xb7, 0xe7, 0xa7, 0x01, 0xbc, 0x34, 0xd6, 0x86, 0xfa, 0x87, 0xdf, 0xae,
        ];
        let mut m = vec![0x01, 0x01, 0x00, 0x14, 0x21, 0x12, 0xa4, 0x42];
        m.extend(id);
        // An unrelated attribute padded to 4 bytes.
        m.extend([0x80, 0x22, 0x00, 0x03, b'a', b'b', b'c', 0x20]);
        m.extend([
            0x00, 0x20, 0x00, 0x08, 0x00, 0x01, 0xa1, 0x47, 0xe1, 0x12, 0xa6, 0x43,
        ]);
        assert_eq!(
            parse_binding(&m, &id),
            Some("192.0.2.1:32853".parse().expect("addr"))
        );
        assert_eq!(parse_binding(&m, &[0; 12]), None);
        assert_eq!(parse_binding(&m[..30], &id), None);
    }

    #[tokio::test]
    async fn learns_external_address_from_stun() {
        let server = UdpSocket::bind("127.0.0.1:0").await.expect("bind");
        let at = server.local_addr().expect("addr");
        tokio::spawn(async move {
            let mut buf = [0u8; 100];
            let (n, from) = server.recv_from(&mut buf).await.expect("recv");
            assert_eq!(n, 20);
            let mut m = vec![0x01, 0x01, 0x00, 0x0c];
            m.extend(&buf[4..20]);
            m.extend([0x00, 0x20, 0x00, 0x08, 0x00, 0x01]);
            // 203.0.113.5:4660.
            m.extend([0x12 ^ 0x21, 0x34 ^ 0x12]);
            m.extend([203 ^ 0x21, 0x12, 113 ^ 0xa4, 5 ^ 0x42]);
            server.send_to(&m, from).await.expect("send");
        });
        let s = UdpSocket::bind("127.0.0.1:0").await.expect("bind");
        assert_eq!(
            external(&s, &[at]).await,
            Some("203.0.113.5:4660".parse().expect("addr"))
        );
    }
}
