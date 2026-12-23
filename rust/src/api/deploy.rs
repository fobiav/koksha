//! An own server on a VPS: installation, update, backup over SSH.

use flutter_rust_bridge::frb;
pub use koksha_deploy::install::{Action, BackedUp, InstallOptions, Installed, Mode};

use crate::client::admin::{ServerSettingKind, param_kind};
use crate::deploy;
use crate::error::CoreError;
use crate::frb_generated::StreamSink;
use crate::net::ssh::{SshAuth, SshTarget};

// Installer types get to Dart as they are (one source: the crate koksha-deploy).
#[frb(mirror(Action))]
pub enum _Action {
    Install,
    Update,
    Backup,
    Status,
}

#[frb(mirror(Mode))]
pub enum _Mode {
    Docker,
    Systemd,
}

#[frb(mirror(InstallOptions))]
pub struct _InstallOptions {
    pub domain: String,
    pub name: String,
    pub registration: String,
    pub mode: Mode,
    pub caddy: bool,
    pub voice: bool,
    pub port: u16,
    pub mem_limit: String,
    pub auto_update: bool,
    pub image: Option<String>,
    pub binary_url: Option<String>,
    pub settings: Vec<(String, String)>,
}

#[frb(mirror(Installed))]
pub struct _Installed {
    pub url: String,
    pub domain: String,
    pub registration: String,
    pub invite: String,
    pub calls: bool,
}

#[frb(mirror(BackedUp))]
pub struct _BackedUp {
    pub backup: String,
    pub size: u64,
}

/// Login to a VPS. The password and key are not stored anywhere.
pub struct SshLogin {
    pub host: String,
    pub port: u16,
    pub user: String,
    pub password: Option<String>,
    /// A private OpenSSH key (text of the file) instead of a password.
    pub key_pem: Option<String>,
    pub key_passphrase: Option<String>,
    /// The server key fingerprint the person confirmed (`SHA256:…`).
    pub host_key: Option<String>,
}

impl SshLogin {
    fn target(self) -> SshTarget {
        let auth = match self.key_pem.filter(|k| !k.trim().is_empty()) {
            Some(pem) => SshAuth::Key {
                pem,
                passphrase: self.key_passphrase.filter(|p| !p.is_empty()),
            },
            None => SshAuth::Password(self.password.unwrap_or_default()),
        };
        SshTarget {
            host: self.host,
            port: self.port,
            user: self.user,
            auth,
            host_key: self.host_key,
        }
    }
}

/// What kind of progress line it is.
pub enum DeployEventKind {
    /// A step has started (names are in [`deploy_steps`]).
    Step,
    /// A log line.
    Log,
    /// The task has finished, the result is in `outcome`. The last event of the stream.
    Done,
    /// The task stopped with an error, which is in `error`. The last event of the stream.
    Failed,
}

/// Progress of a task.
pub struct DeployEvent {
    pub kind: DeployEventKind,
    pub text: String,
    pub outcome: Option<DeployOutcome>,
    pub error: Option<CoreError>,
}

impl DeployEvent {
    fn line(kind: DeployEventKind, text: String) -> Self {
        Self {
            kind,
            text,
            outcome: None,
            error: None,
        }
    }
}

pub struct DeployOutcome {
    /// To remember for later logins.
    pub host_key: String,
    pub installed: Option<Installed>,
    pub backup: Option<BackedUp>,
}

/// A server setting for the advanced mode.
pub struct ServerParam {
    pub env: String,
    pub default_value: String,
    pub help: String,
    pub kind: ServerSettingKind,
    pub choices: Vec<String>,
}

/// Simple mode settings for a host: the domain is the host itself or `1-2-3-4.sslip.io` for an IP.
#[frb(sync)]
pub fn deploy_simple_options(host: String) -> InstallOptions {
    InstallOptions::simple(&deploy::domain_for_host(&host))
}

/// Server settings available in the advanced mode.
#[frb(sync)]
pub fn deploy_server_params() -> Vec<ServerParam> {
    koksha_deploy::params::PARAMS
        .iter()
        .filter(|p| !p.managed)
        .map(|p| {
            let (kind, choices) = param_kind(p.kind);
            ServerParam {
                env: p.env.to_owned(),
                default_value: p.default.to_owned(),
                help: p.help.to_owned(),
                kind,
                choices,
            }
        })
        .collect()
}

/// Steps of a task in order (for the progress bar).
#[frb(sync)]
pub fn deploy_steps(action: Action, own_image: bool) -> Vec<String> {
    deploy::steps(action, own_image)
        .iter()
        .map(|s| (*s).to_owned())
        .collect()
}

/// Fingerprint of the server key before login, to show the person for confirmation.
pub async fn deploy_host_key(host: String, port: u16) -> Result<String, CoreError> {
    deploy::host_key(&host, port).await
}

/// Install, update, check or back up. The stream ends with `Done` (with the result) or `Failed`
/// (with the error).
pub async fn deploy_run(
    login: SshLogin,
    action: Action,
    options: Option<InstallOptions>,
    sink: StreamSink<DeployEvent>,
) {
    let result = deploy::run(&login.target(), action, options, |e| {
        let (kind, text) = match e {
            koksha_deploy::install::Event::Step(s) => (DeployEventKind::Step, s),
            koksha_deploy::install::Event::Log(l) => (DeployEventKind::Log, l),
            _ => return,
        };
        let _ = sink.add(DeployEvent::line(kind, text.clone()));
    })
    .await;
    let last = match result {
        Ok(out) => DeployEvent {
            outcome: Some(DeployOutcome {
                host_key: out.host_key,
                installed: out.installed,
                backup: out.backup,
            }),
            ..DeployEvent::line(DeployEventKind::Done, String::new())
        },
        Err(e) => DeployEvent {
            error: Some(e),
            ..DeployEvent::line(DeployEventKind::Failed, String::new())
        },
    };
    let _ = sink.add(last);
}

/// Download a backup archive from the VPS to `local_path`.
pub async fn deploy_download(
    login: SshLogin,
    remote_path: String,
    local_path: String,
) -> Result<u64, CoreError> {
    deploy::download(
        &login.target(),
        &remote_path,
        std::path::Path::new(&local_path),
    )
    .await
}
