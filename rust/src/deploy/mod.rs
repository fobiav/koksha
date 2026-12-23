//! Installation, update and backup of an own server over SSH (spec 08 of the server).
//!
//! The script and parsing of its progress are in the shared crate `koksha-deploy`; SSH is in
//! `net::ssh`. Here is only the order of actions: log in, choose how to get root, hand over the
//! script, collect the result.

use koksha_deploy::install::{Action, BackedUp, Event, InstallOptions, Installed, Job};

use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::ssh::{Ssh, SshTarget};

/// How many last log lines to attach to an error.
const TAIL: usize = 12;

/// Result of a task.
#[derive(Debug, Clone, Default)]
pub struct Outcome {
    /// Fingerprint of the server key, to remember for later logins.
    pub host_key: String,
    pub installed: Option<Installed>,
    pub backup: Option<BackedUp>,
}

/// How to run a command as root.
enum Elevation {
    Root,
    /// sudo without a password.
    SudoNoPassword,
    /// sudo with the login password (the first line of input).
    SudoPassword(String),
}

impl Elevation {
    async fn detect(ssh: &Ssh, target: &SshTarget) -> CoreResult<Self> {
        if ssh.root {
            return Ok(Self::Root);
        }
        let probe = ssh.run("sudo -n true", b"", |_| {}).await?;
        if probe.status == 0 {
            return Ok(Self::SudoNoPassword);
        }
        target
            .password()
            .map(|p| Self::SudoPassword(p.to_owned()))
            .ok_or_else(|| {
                CoreError::new(
                    CoreErrorKind::SshAuth,
                    "root or sudo is needed; for sudo with a password log in by password",
                )
            })
    }

    /// The command and the beginning of its input. `-k`: sudo always asks for the password, so the
    /// first line of input never reaches the shell as a command.
    fn wrap(&self, command: &str) -> (String, Vec<u8>) {
        match self {
            Self::Root => (command.to_owned(), Vec::new()),
            Self::SudoNoPassword => (format!("sudo -n {command}"), Vec::new()),
            Self::SudoPassword(p) => (
                format!("sudo -S -k -p '' {command}"),
                format!("{p}\n").into_bytes(),
            ),
        }
    }
}

/// Domain for the simple mode: the host itself, and for an IP `1-2-3-4.sslip.io` (Let's Encrypt
/// issues a certificate for such a domain).
pub fn domain_for_host(host: &str) -> String {
    let host = host.trim().to_ascii_lowercase();
    koksha_deploy::install::sslip_domain(&host).unwrap_or(host)
}

/// Steps of the script in order for an action (the same order as in `install.sh`).
/// `own_image`: a Docker image instead of the released program, nothing to download separately.
pub fn steps(action: Action, own_image: bool) -> Vec<&'static str> {
    let mut s: Vec<&'static str> = match action {
        Action::Install => vec!["check", "deps", "files", "binary", "start", "wait", "done"],
        Action::Update => vec!["check", "files", "binary", "start", "wait", "done"],
        Action::Backup => vec!["check", "backup", "done"],
        Action::Status => vec!["check", "wait", "done"],
    };
    if own_image {
        s.retain(|x| *x != "binary");
    }
    s
}

/// Fingerprint of the server key without logging in (to show the person before the first login).
pub async fn host_key(host: &str, port: u16) -> CoreResult<String> {
    Ssh::probe(host, port).await
}

/// Run an installer task. `on_event` gets steps and log lines.
pub async fn run(
    target: &SshTarget,
    action: Action,
    options: Option<InstallOptions>,
    mut on_event: impl FnMut(&Event),
) -> CoreResult<Outcome> {
    if let Some(o) = &options {
        o.check_settings()
            .map_err(|e| CoreError::new(CoreErrorKind::Install, e))?;
    }
    let ssh = Ssh::connect(target).await?;
    let elevation = Elevation::detect(&ssh, target).await?;
    let job = Job::new(action, options);
    let (command, mut input) = elevation.wrap("bash -s");
    input.extend_from_slice(job.script().as_bytes());

    let mut outcome = Outcome {
        host_key: ssh.host_key.clone(),
        ..Outcome::default()
    };
    let mut error = None;
    let mut result = None;
    let mut tail: Vec<String> = Vec::new();
    let exit = ssh
        .run(&command, &input, |line| {
            let event = Event::parse(line);
            match &event {
                Event::Result(v) => result = Some(v.clone()),
                Event::Error { step, message } => error = Some(format!("{step}: {message}")),
                Event::Log(l) => {
                    tail.push(l.clone());
                    if tail.len() > TAIL {
                        tail.remove(0);
                    }
                }
                Event::Step(_) => {}
            }
            on_event(&event);
        })
        .await;
    ssh.close().await;
    let exit = exit?;
    if let Some(e) = error {
        return Err(CoreError::new(CoreErrorKind::Install, e));
    }
    if exit.status != 0 {
        let log = tail.join("\n");
        let kind = if log.contains("sudo:") {
            CoreErrorKind::SshAuth
        } else {
            CoreErrorKind::Install
        };
        return Err(CoreError::new(kind, format!("code {}: {log}", exit.status)));
    }
    let result = result.ok_or_else(|| CoreError::new(CoreErrorKind::Install, "no result"))?;
    let bad = |e: serde_json::Error| CoreError::new(CoreErrorKind::Install, format!("result: {e}"));
    match action {
        Action::Backup => outcome.backup = Some(serde_json::from_value(result).map_err(bad)?),
        _ => outcome.installed = Some(serde_json::from_value(result).map_err(bad)?),
    }
    Ok(outcome)
}

/// Download a file from the VPS (a backup archive) to `local`. Returns its size.
pub async fn download(
    target: &SshTarget,
    remote: &str,
    local: &std::path::Path,
) -> CoreResult<u64> {
    use std::io::Write;
    let ssh = Ssh::connect(target).await?;
    let elevation = Elevation::detect(&ssh, target).await?;
    let quoted = koksha_deploy::install::shell_quote(remote);
    let (command, input) = elevation.wrap(&format!("cat -- {quoted}"));
    let io = |e: std::io::Error| CoreError::new(CoreErrorKind::Io, e.to_string());
    let part = local.with_extension("part");
    let mut file = std::fs::File::create(&part).map_err(io)?;
    let mut size = 0u64;
    let mut write_err = None;
    let exit = ssh
        .read(&command, &input, |chunk| {
            if write_err.is_none() {
                match file.write_all(chunk) {
                    Ok(()) => size += chunk.len() as u64,
                    Err(e) => write_err = Some(e),
                }
            }
        })
        .await;
    ssh.close().await;
    let exit = exit?;
    if let Some(e) = write_err {
        let _ = std::fs::remove_file(&part);
        return Err(io(e));
    }
    if exit.status != 0 {
        let _ = std::fs::remove_file(&part);
        return Err(CoreError::new(
            CoreErrorKind::Install,
            format!("cat: code {}", exit.status),
        ));
    }
    file.sync_all().map_err(io)?;
    std::fs::rename(&part, local).map_err(io)?;
    Ok(size)
}
