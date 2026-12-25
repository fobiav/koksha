//! Checking a server by its address.

use flutter_rust_bridge::frb;
pub use koksha_proto::ServerInfo;
pub use koksha_proto::relay::RelayInfo;
use koksha_proto::{PROTOCOL_VERSION, SOFTWARE_NAME};

use crate::error::{CoreError, CoreErrorKind};
use crate::net::{Http, normalize_server_url};

// Protocol types get to Dart as they are, there is no separate copy on the Dart side. (Core errors
// are in `crate::error`, the bridge reads it directly, see flutter_rust_bridge.yaml.)
#[frb(mirror(ServerInfo))]
pub struct _ServerInfo {
    pub name: String,
    pub software: String,
    pub version: String,
    pub protocol: u32,
    pub registration_open: bool,
    pub calls: bool,
    pub relay: Option<RelayInfo>,
    pub file_max: u64,
    pub stun: Vec<String>,
    pub telegram: bool,
    pub extensions: bool,
}

#[frb(mirror(RelayInfo))]
pub struct _RelayInfo {
    pub domain: String,
}

/// Result of checking a server.
pub struct ServerCheck {
    /// The address in its normal form (`https://host/`).
    pub url: String,
    pub info: ServerInfo,
    /// Whether the protocol version matches the client's.
    pub compatible: bool,
}

/// The protocol version this client understands.
#[frb(sync)]
pub fn client_protocol_version() -> u32 {
    PROTOCOL_VERSION
}

/// Asks for `/api/info` and checks that it is a compatible Koksha server.
pub async fn check_server(url: String) -> Result<ServerCheck, CoreError> {
    let base = normalize_server_url(&url)?;
    let info_url = base
        .join("api/info")
        .map_err(|e| CoreError::new(CoreErrorKind::InvalidUrl, e.to_string()))?;
    let info: ServerInfo = Http::shared().get_json(info_url, None).await?;
    if info.software != SOFTWARE_NAME {
        return Err(CoreError::new(
            CoreErrorKind::NotKoksha,
            format!("software = {}", info.software),
        ));
    }
    Ok(ServerCheck {
        url: base.to_string(),
        compatible: info.protocol == PROTOCOL_VERSION,
        info,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::io::{AsyncReadExt, AsyncWriteExt};

    /// A mini server for one request that answers with the given body.
    async fn serve_once(status: &'static str, body: &'static str) -> String {
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("bind");
        let addr = listener.local_addr().expect("addr");
        tokio::spawn(async move {
            let (mut sock, _) = listener.accept().await.expect("accept");
            let mut buf = [0u8; 1024];
            let _ = sock.read(&mut buf).await;
            let resp = format!(
                "HTTP/1.1 {status}\r\ncontent-type: application/json\r\ncontent-length: {}\r\nconnection: close\r\n\r\n{body}",
                body.len()
            );
            let _ = sock.write_all(resp.as_bytes()).await;
        });
        format!("http://{addr}")
    }

    #[tokio::test]
    async fn accepts_koksha_server() {
        let url = serve_once(
            "200 OK",
            r#"{"name":"Test","software":"koksha","version":"0.1.0","protocol":0,"registration_open":true}"#,
        )
        .await;
        let check = check_server(url).await.expect("check");
        assert!(check.compatible);
        assert_eq!(check.info.name, "Test");
    }

    #[tokio::test]
    async fn rejects_other_software() {
        let url = serve_once("200 OK", r#"{"app_name":"Koksha"}"#).await;
        assert_eq!(
            check_server(url).await.err().expect("err").kind,
            CoreErrorKind::NotKoksha
        );
    }

    #[tokio::test]
    async fn passes_api_errors() {
        let url = serve_once("404 Not Found", r#"{"code":"not_found","message":"no"}"#).await;
        let err = check_server(url).await.err().expect("err");
        assert_eq!(err.kind, CoreErrorKind::Api);
        assert_eq!(err.api_code, Some(koksha_proto::ErrorCode::NotFound));
    }
}
