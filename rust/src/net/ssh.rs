//! SSH to a VPS (server installation). Only what the installer needs: login by password or key,
//! checking the server key, a command with input and line-by-line output.

use std::sync::Arc;
use std::time::Duration;

use russh::keys::{HashAlg, PrivateKeyWithHashAlg, PublicKeyOrCertificate, decode_secret_key};
use russh::{ChannelMsg, client};

use crate::error::{CoreError, CoreErrorKind, CoreResult};

const CONNECT_TIMEOUT: Duration = Duration::from_secs(15);

/// Where and how to log in.
#[derive(Debug, Clone)]
pub struct SshTarget {
    pub host: String,
    pub port: u16,
    pub user: String,
    pub auth: SshAuth,
    /// Remembered fingerprint of the server key (`SHA256:…`). `None` for the first login: any key
    /// is accepted and the fingerprint is returned to be shown to the person.
    pub host_key: Option<String>,
}

#[derive(Debug, Clone)]
pub enum SshAuth {
    Password(String),
    /// A private OpenSSH key (text) and its passphrase.
    Key {
        pem: String,
        passphrase: Option<String>,
    },
}

impl SshTarget {
    pub fn password(&self) -> Option<&str> {
        match &self.auth {
            SshAuth::Password(p) => Some(p),
            SshAuth::Key { .. } => None,
        }
    }
}

struct Checker {
    expected: Option<String>,
    seen: Arc<std::sync::Mutex<Option<String>>>,
}

fn fingerprint(key: &PublicKeyOrCertificate) -> String {
    let data = match key {
        PublicKeyOrCertificate::PublicKey { key, .. } => key.key_data().clone(),
        PublicKeyOrCertificate::Certificate(c) => c.public_key().clone(),
    };
    data.fingerprint(HashAlg::Sha256).to_string()
}

impl client::Handler for Checker {
    type Error = russh::Error;

    async fn check_server_key(
        &mut self,
        key: &PublicKeyOrCertificate,
    ) -> Result<bool, Self::Error> {
        let fp = fingerprint(key);
        let ok = self.expected.as_ref().is_none_or(|e| *e == fp);
        *self.seen.lock().unwrap_or_else(|e| e.into_inner()) = Some(fp);
        Ok(ok)
    }
}

/// An open connection.
pub struct Ssh {
    handle: client::Handle<Checker>,
    /// Fingerprint of the server key.
    pub host_key: String,
    /// Logged in as root (otherwise commands go through sudo).
    pub root: bool,
}

/// Result of a command.
pub struct Exit {
    pub status: u32,
}

fn network(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Network, format!("ssh: {e}"))
}

impl Ssh {
    /// Handshake only: learn the fingerprint of the server key without logging in.
    pub async fn probe(host: &str, port: u16) -> CoreResult<String> {
        let seen = Arc::new(std::sync::Mutex::new(None));
        let checker = Checker {
            expected: None,
            seen: seen.clone(),
        };
        let addr = (host.trim().to_owned(), port);
        let connecting = client::connect(Arc::new(client::Config::default()), addr, checker);
        let handle = tokio::time::timeout(CONNECT_TIMEOUT, connecting)
            .await
            .map_err(|_| network("the server did not answer"))?
            .map_err(network)?;
        let _ = handle
            .disconnect(russh::Disconnect::ByApplication, "", "ru")
            .await;
        let fp = seen.lock().unwrap_or_else(|e| e.into_inner()).clone();
        fp.ok_or_else(|| network("the server sent no key"))
    }

    pub async fn connect(target: &SshTarget) -> CoreResult<Self> {
        let seen = Arc::new(std::sync::Mutex::new(None));
        let checker = Checker {
            expected: target.host_key.clone(),
            seen: seen.clone(),
        };
        let config = Arc::new(client::Config {
            inactivity_timeout: Some(Duration::from_secs(600)),
            keepalive_interval: Some(Duration::from_secs(20)),
            ..client::Config::default()
        });
        let addr = (target.host.trim().to_owned(), target.port);
        let connecting = client::connect(config, addr, checker);
        let result = tokio::time::timeout(CONNECT_TIMEOUT, connecting)
            .await
            .map_err(|_| network("the server did not answer"))?;
        let seen = seen.lock().unwrap_or_else(|e| e.into_inner()).clone();
        let mut handle = match result {
            Ok(h) => h,
            Err(e) => {
                if let (Some(expected), Some(seen)) = (&target.host_key, &seen)
                    && expected != seen
                {
                    return Err(CoreError::new(
                        CoreErrorKind::HostKeyChanged,
                        format!("expected {expected}, the server sent {seen}"),
                    ));
                }
                return Err(network(e));
            }
        };
        let host_key = seen.ok_or_else(|| network("the server sent no key"))?;
        let user = target.user.trim().to_owned();
        let auth = match &target.auth {
            SshAuth::Password(p) => handle.authenticate_password(&user, p).await,
            SshAuth::Key { pem, passphrase } => {
                let key = decode_secret_key(pem, passphrase.as_deref())
                    .map_err(|e| CoreError::new(CoreErrorKind::SshAuth, format!("key: {e}")))?;
                let hash = handle
                    .best_supported_rsa_hash()
                    .await
                    .map_err(network)?
                    .flatten();
                handle
                    .authenticate_publickey(&user, PrivateKeyWithHashAlg::new(Arc::new(key), hash))
                    .await
            }
        }
        .map_err(network)?;
        if !auth.success() {
            return Err(CoreError::new(CoreErrorKind::SshAuth, "login not accepted"));
        }
        Ok(Self {
            handle,
            host_key,
            root: user == "root",
        })
    }

    /// Run a command: pass `input` to stdin and every line of stdout and stderr to `on_line`.
    /// Returns the exit code.
    pub async fn run(
        &self,
        command: &str,
        input: &[u8],
        mut on_line: impl FnMut(&str),
    ) -> CoreResult<Exit> {
        let mut ch = self.handle.channel_open_session().await.map_err(network)?;
        ch.exec(true, command).await.map_err(network)?;
        ch.data(input).await.map_err(network)?;
        ch.eof().await.map_err(network)?;
        let mut out = LineBuffer::default();
        let mut err = LineBuffer::default();
        let mut status = None;
        while let Some(msg) = ch.wait().await {
            match msg {
                ChannelMsg::Data { data } => out.push(&data, &mut on_line),
                ChannelMsg::ExtendedData { data, .. } => err.push(&data, &mut on_line),
                ChannelMsg::ExitStatus { exit_status } => status = Some(exit_status),
                ChannelMsg::Close => break,
                _ => {}
            }
        }
        out.finish(&mut on_line);
        err.finish(&mut on_line);
        Ok(Exit {
            status: status.unwrap_or(255),
        })
    }

    /// Run a command and collect its stdout as bytes (for downloading a file).
    pub async fn read(
        &self,
        command: &str,
        input: &[u8],
        mut on_chunk: impl FnMut(&[u8]),
    ) -> CoreResult<Exit> {
        let mut ch = self.handle.channel_open_session().await.map_err(network)?;
        ch.exec(true, command).await.map_err(network)?;
        ch.data(input).await.map_err(network)?;
        ch.eof().await.map_err(network)?;
        let mut status = None;
        while let Some(msg) = ch.wait().await {
            match msg {
                ChannelMsg::Data { data } => on_chunk(&data),
                ChannelMsg::ExitStatus { exit_status } => status = Some(exit_status),
                ChannelMsg::Close => break,
                _ => {}
            }
        }
        Ok(Exit {
            status: status.unwrap_or(255),
        })
    }

    pub async fn close(self) {
        let _ = self
            .handle
            .disconnect(russh::Disconnect::ByApplication, "", "ru")
            .await;
    }
}

/// Joining output into lines (data comes in pieces).
#[derive(Default)]
struct LineBuffer(Vec<u8>);

impl LineBuffer {
    fn push(&mut self, data: &[u8], on_line: &mut impl FnMut(&str)) {
        self.0.extend_from_slice(data);
        while let Some(i) = self.0.iter().position(|b| *b == b'\n') {
            let line: Vec<u8> = self.0.drain(..=i).collect();
            on_line(String::from_utf8_lossy(&line).trim_end_matches(['\r', '\n']));
        }
    }

    fn finish(&mut self, on_line: &mut impl FnMut(&str)) {
        if !self.0.is_empty() {
            on_line(&String::from_utf8_lossy(&self.0));
            self.0.clear();
        }
    }
}
