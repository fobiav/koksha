//! Requests of extensions: only `https` to the sites from the header, never into the home network,
//! without cookies and with every redirect checked again.

use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};
use std::sync::{Arc, OnceLock};
use std::time::Duration;

use reqwest::dns::{Addrs, Name, Resolve, Resolving};
use reqwest::header::{HeaderMap, HeaderName, HeaderValue};
use reqwest::{Method, Url};
use serde_json::{Value, json};

const TIMEOUT: Duration = Duration::from_secs(20);
const REDIRECTS: usize = 3;
const REQUEST_MAX: usize = 256 << 10;
const ANSWER_MAX: usize = 1 << 20;

/// Headers that describe the connection or the person, not the request.
const FORBIDDEN: [&str; 9] = [
    "host",
    "cookie",
    "connection",
    "content-length",
    "transfer-encoding",
    "upgrade",
    "te",
    "trailer",
    "user-agent",
];

/// An address of the open internet: not this computer, not the home network, not a service address
/// of a hosting.
fn is_public(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => is_public_v4(ip),
        IpAddr::V6(ip) => is_public_v6(ip),
    }
}

fn is_public_v4(ip: Ipv4Addr) -> bool {
    let [a, b, c, _] = ip.octets();
    !(ip.is_private()
        || ip.is_loopback()
        || ip.is_link_local()
        || ip.is_broadcast()
        || ip.is_documentation()
        || ip.is_multicast()
        || a == 0
        || a >= 240
        // Addresses of providers (CGNAT), protocol assignments, measurements.
        || (a == 100 && (64..128).contains(&b))
        || (a == 192 && b == 0 && c == 0)
        || (a == 198 && (b == 18 || b == 19)))
}

fn is_public_v6(ip: Ipv6Addr) -> bool {
    // An IPv4 address inside an IPv6 one, in all its forms.
    if let Some(v4) = ip.to_ipv4() {
        return is_public_v4(v4);
    }
    let s = ip.segments();
    let nat64 = s[0] == 0x64 && s[1] == 0xff9b;
    let teredo_or_docs = s[0] == 0x2001 && (s[1] < 0x200 || s[1] == 0xdb8);
    let six_to_four = s[0] == 0x2002;
    // Global unicast is 2000::/3; everything else is local or special.
    (s[0] & 0xe000) == 0x2000 && !nat64 && !teredo_or_docs && !six_to_four
}

/// Gives the connection only public addresses, so a site name cannot point into the home network.
struct PublicOnly;

impl Resolve for PublicOnly {
    fn resolve(&self, name: Name) -> Resolving {
        Box::pin(async move {
            let found: Vec<SocketAddr> = tokio::net::lookup_host((name.as_str(), 0))
                .await?
                .filter(|a| is_public(a.ip()))
                .collect();
            if found.is_empty() {
                return Err("the site has no public address".into());
            }
            Ok(Box::new(found.into_iter()) as Addrs)
        })
    }
}

fn client() -> &'static reqwest::Client {
    static CLIENT: OnceLock<reqwest::Client> = OnceLock::new();
    CLIENT.get_or_init(|| {
        reqwest::Client::builder()
            .tls_backend_preconfigured(crate::net::tls_config())
            .timeout(TIMEOUT)
            .redirect(reqwest::redirect::Policy::none())
            .dns_resolver(Arc::new(PublicOnly))
            .no_proxy()
            .https_only(true)
            .user_agent("Mozilla/5.0 (compatible; KokshaExtension/1)")
            .build()
            .expect("fixed settings")
    })
}

/// Checks an address against the list of the header.
pub fn allowed(url: &str, hosts: &[String]) -> Result<Url, String> {
    let url = Url::parse(url).map_err(|e| format!("the address {url:?}: {e}"))?;
    let host = url.host_str().unwrap_or("");
    if url.scheme() != "https" || url.port().is_some() {
        return Err("only https without a port".into());
    }
    if !url.username().is_empty() || url.password().is_some() {
        return Err("no name and password in the address".into());
    }
    if !hosts.iter().any(|h| h == host) {
        return Err(format!("{host:?} is not in \"hosts\" of the header"));
    }
    Ok(url)
}

/// A request that has passed all checks.
#[derive(Debug)]
pub struct Request {
    url: Url,
    method: Method,
    headers: HeaderMap,
    body: Option<String>,
}

impl Request {
    pub fn read(v: &Value, hosts: &[String]) -> Result<Self, String> {
        let url = allowed(v["url"].as_str().unwrap_or(""), hosts)?;
        let method = match v["method"].as_str().unwrap_or("GET") {
            "GET" => Method::GET,
            "POST" => Method::POST,
            "PUT" => Method::PUT,
            "PATCH" => Method::PATCH,
            "DELETE" => Method::DELETE,
            other => return Err(format!("the method {other:?}")),
        };
        let mut headers = HeaderMap::new();
        for (name, value) in v["headers"].as_object().into_iter().flatten().take(30) {
            let name = name.to_ascii_lowercase();
            if FORBIDDEN.contains(&&*name) || name.starts_with("proxy-") || name.starts_with("sec-")
            {
                return Err(format!("the header {name:?} is not allowed"));
            }
            let value = value
                .as_str()
                .map_or_else(|| value.to_string(), str::to_owned);
            headers.insert(
                HeaderName::from_bytes(name.as_bytes()).map_err(|e| e.to_string())?,
                HeaderValue::from_str(&value).map_err(|e| e.to_string())?,
            );
        }
        let body = v["body"].as_str().map(str::to_owned);
        if body.as_ref().is_some_and(|b| b.len() > REQUEST_MAX) {
            return Err("the request is larger than 256 KB".into());
        }
        Ok(Self {
            url,
            method,
            headers,
            body,
        })
    }

    pub fn host(&self) -> &str {
        self.url.host_str().unwrap_or("")
    }
}

/// `{status, body}` or `{error}`.
pub async fn fetch(request: Request, hosts: Vec<String>) -> Value {
    match go(request, &hosts).await {
        Ok((status, body)) => json!({ "status": status, "body": body }),
        Err(e) => json!({ "error": e }),
    }
}

async fn go(r: Request, hosts: &[String]) -> Result<(u16, String), String> {
    let Request {
        mut url,
        mut method,
        mut headers,
        mut body,
    } = r;
    for _ in 0..=REDIRECTS {
        let mut request = client()
            .request(method.clone(), url.clone())
            .headers(headers.clone());
        if let Some(b) = &body {
            request = request.body(b.clone());
        }
        // The text of an error may hold the whole address with what is in it.
        let mut answer = request
            .send()
            .await
            .map_err(|e| e.without_url().to_string())?;
        let to = answer
            .status()
            .is_redirection()
            .then(|| answer.headers().get("location"))
            .flatten()
            .and_then(|l| l.to_str().ok());
        if let Some(to) = to {
            let next = url.join(to).map_err(|e| e.to_string())?;
            let next = allowed(next.as_str(), hosts)?;
            if next.host_str() != url.host_str() {
                headers.remove("authorization");
            }
            if !matches!(answer.status().as_u16(), 307 | 308) {
                method = Method::GET;
                body = None;
            }
            url = next;
            continue;
        }
        let mut bytes = Vec::new();
        while let Some(part) = answer
            .chunk()
            .await
            .map_err(|e| e.without_url().to_string())?
        {
            bytes.extend_from_slice(&part);
            if bytes.len() > ANSWER_MAX {
                return Err("the answer is larger than 1 MB".into());
            }
        }
        return Ok((
            answer.status().as_u16(),
            String::from_utf8_lossy(&bytes).into_owned(),
        ));
    }
    Err("too many redirects".into())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_sites_of_the_header() {
        let hosts = ["api.example.com".to_owned()];
        assert!(allowed("https://api.example.com/v1?q=1", &hosts).is_ok());
        for url in [
            "http://api.example.com/",
            "https://api.example.com:8443/",
            "https://api.example.com.evil.org/",
            "https://evil.org/api.example.com",
            "https://api.example.com@evil.org/",
            "https://user:secret@api.example.com/",
            "https://127.0.0.1/",
            "https://[::1]/",
            "file:///etc/passwd",
            "koksha://join",
            "",
        ] {
            assert!(allowed(url, &hosts).is_err(), "{url}");
        }
    }

    #[test]
    fn home_and_service_addresses_are_closed() {
        for ip in [
            "127.0.0.1",
            "10.0.0.5",
            "172.20.1.1",
            "192.168.1.1",
            "169.254.169.254",
            "100.64.0.1",
            "0.0.0.0",
            "224.0.0.1",
            "255.255.255.255",
            "::1",
            "::",
            "fe80::1",
            "fd00::1",
            "::ffff:192.168.1.1",
            "::127.0.0.1",
            "64:ff9b::c0a8:101",
            "2002:c0a8:101::",
            "2001:db8::1",
        ] {
            assert!(!is_public(ip.parse().expect(ip)), "{ip}");
        }
        for ip in ["1.1.1.1", "93.184.216.34", "2606:4700:4700::1111"] {
            assert!(is_public(ip.parse().expect(ip)), "{ip}");
        }
    }

    #[test]
    fn headers_of_the_connection_are_refused() {
        let hosts = ["a.com".to_owned()];
        let with = |h: &str| {
            Request::read(
                &json!({ "url": "https://a.com/", "headers": { h: "x" } }),
                &hosts,
            )
        };
        assert!(with("Authorization").is_ok());
        for h in ["Host", "cookie", "Proxy-Authorization", "User-Agent"] {
            assert!(with(h).is_err(), "{h}");
        }
    }
}
