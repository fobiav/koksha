//! Installation over SSH: the real core client against an SSH server in the test. The server runs
//! commands in bash, the installation script runs in dry-run mode (`INSTALL_DRY_RUN=1`, without apt
//! and Docker) into a separate folder.

use std::collections::HashMap;
use std::path::PathBuf;
use std::process::Stdio;
use std::sync::Arc;

use koksha_core::deploy;
use koksha_core::error::CoreErrorKind;
use koksha_core::net::ssh::{SshAuth, SshTarget};
use koksha_deploy::install::{Action, Event, InstallOptions};
use russh::keys::PrivateKey;
use russh::keys::ssh_key::private::Ed25519Keypair;
use russh::server::{self, Auth, Msg, Session};
use russh::{Channel, ChannelId};
use tokio::io::{AsyncReadExt, AsyncWriteExt};

const PASSWORD: &str = "the right password";

#[derive(Clone)]
struct Server {
    /// Where the script puts files instead of /opt/koksha.
    root: PathBuf,
}

struct Conn {
    root: PathBuf,
    /// The command and collected input of the channel (given to the process whole at EOF).
    pending: HashMap<ChannelId, (String, Vec<u8>)>,
}

impl server::Server for Server {
    type Handler = Conn;
    fn new_client(&mut self, _: Option<std::net::SocketAddr>) -> Conn {
        Conn {
            root: self.root.clone(),
            pending: HashMap::new(),
        }
    }
}

impl server::Handler for Conn {
    type Error = russh::Error;

    async fn auth_password(&mut self, user: &str, password: &str) -> Result<Auth, Self::Error> {
        Ok(if user == "root" && password == PASSWORD {
            Auth::Accept
        } else {
            Auth::reject()
        })
    }

    async fn channel_open_session(
        &mut self,
        _channel: Channel<Msg>,
        reply: server::ChannelOpenHandle,
        _session: &mut Session,
    ) -> Result<(), Self::Error> {
        reply.accept().await;
        Ok(())
    }

    async fn exec_request(
        &mut self,
        channel: ChannelId,
        data: &[u8],
        session: &mut Session,
    ) -> Result<(), Self::Error> {
        let command = String::from_utf8_lossy(data).into_owned();
        self.pending.insert(channel, (command, Vec::new()));
        session.channel_success(channel)?;
        Ok(())
    }

    async fn data(
        &mut self,
        channel: ChannelId,
        data: &[u8],
        _session: &mut Session,
    ) -> Result<(), Self::Error> {
        if let Some((_, buf)) = self.pending.get_mut(&channel) {
            buf.extend_from_slice(data);
        }
        Ok(())
    }

    async fn channel_eof(
        &mut self,
        channel: ChannelId,
        session: &mut Session,
    ) -> Result<(), Self::Error> {
        let Some((command, input)) = self.pending.remove(&channel) else {
            return Ok(());
        };
        let root = self.root.display().to_string();
        let input = String::from_utf8_lossy(&input).replace(
            "export INSTALL_ROOT='/opt/koksha'",
            &format!("export INSTALL_ROOT='{root}'"),
        );
        let handle = session.handle();
        tokio::spawn(async move {
            let mut child = tokio::process::Command::new("bash")
                .arg("-c")
                .arg(&command)
                .env("INSTALL_DRY_RUN", "1")
                .stdin(Stdio::piped())
                .stdout(Stdio::piped())
                .stderr(Stdio::piped())
                .spawn()
                .expect("bash");
            let mut stdin = child.stdin.take().expect("stdin");
            stdin.write_all(input.as_bytes()).await.expect("write");
            drop(stdin);
            let mut out = Vec::new();
            child
                .stdout
                .take()
                .expect("stdout")
                .read_to_end(&mut out)
                .await
                .expect("read");
            let mut err = Vec::new();
            child
                .stderr
                .take()
                .expect("stderr")
                .read_to_end(&mut err)
                .await
                .expect("read");
            let status = child.wait().await.expect("wait");
            // Smaller pieces, like a real sshd.
            for part in out.chunks(700) {
                let _ = handle.data(channel, part.to_vec()).await;
            }
            if !err.is_empty() {
                let _ = handle.extended_data(channel, 1, err).await;
            }
            let code = u32::try_from(status.code().unwrap_or(1)).unwrap_or(1);
            let _ = handle.exit_status_request(channel, code).await;
            let _ = handle.eof(channel).await;
            let _ = handle.close(channel).await;
        });
        Ok(())
    }
}

async fn start_server(root: PathBuf) -> u16 {
    let key = PrivateKey::from(Ed25519Keypair::from_seed(&[7; 32]));
    let config = Arc::new(server::Config {
        keys: vec![key],
        auth_rejection_time: std::time::Duration::from_millis(10),
        auth_rejection_time_initial: Some(std::time::Duration::from_millis(0)),
        ..server::Config::default()
    });
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let port = listener.local_addr().expect("addr").port();
    tokio::spawn(async move {
        let mut srv = Server { root };
        loop {
            let Ok((socket, addr)) = listener.accept().await else {
                return;
            };
            let handler = server::Server::new_client(&mut srv, Some(addr));
            let config = config.clone();
            tokio::spawn(async move {
                let _ = server::run_stream(config, socket, handler).await;
            });
        }
    });
    port
}

fn temp_root() -> PathBuf {
    let n = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0);
    let dir = std::env::temp_dir().join(format!("koksha-client-deploy-{}-{n}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("dir");
    dir
}

fn target(port: u16, password: &str, host_key: Option<String>) -> SshTarget {
    SshTarget {
        host: "127.0.0.1".into(),
        port,
        user: "root".into(),
        auth: SshAuth::Password(password.into()),
        host_key,
    }
}

#[tokio::test]
async fn install_update_backup_over_ssh() {
    let root = temp_root();
    let port = start_server(root.clone()).await;

    // The fingerprint before login is the same as after it.
    let fp = deploy::host_key("127.0.0.1", port).await.expect("probe");
    assert!(fp.starts_with("SHA256:"), "{fp}");

    let mut steps = Vec::new();
    let mut opts = InstallOptions::simple(&deploy::domain_for_host("10.1.2.3"));
    opts.settings = vec![("KOKSHA_FILE_MAX_MB".into(), "200".into())];
    let out = deploy::run(
        &target(port, PASSWORD, None),
        Action::Install,
        Some(opts),
        |e| {
            if let Event::Step(s) = e {
                steps.push(s.clone());
            }
        },
    )
    .await
    .expect("install");
    assert_eq!(out.host_key, fp);
    assert_eq!(steps, deploy::steps(Action::Install, false));
    let installed = out.installed.expect("installed");
    assert_eq!(installed.url, "https://10-1-2-3.sslip.io");
    assert_eq!(installed.invite.len(), 12);
    let env = std::fs::read_to_string(root.join(".env")).expect("env");
    assert!(env.contains("KOKSHA_FILE_MAX_MB=200"));

    // Update with a remembered key.
    let out = deploy::run(
        &target(port, PASSWORD, Some(fp.clone())),
        Action::Update,
        None,
        |_| {},
    )
    .await
    .expect("update");
    assert_eq!(out.installed.expect("installed").invite, installed.invite);

    // Backup and downloading the archive.
    std::fs::write(root.join("data/koksha.db"), b"db").expect("db");
    let out = deploy::run(
        &target(port, PASSWORD, Some(fp.clone())),
        Action::Backup,
        None,
        |_| {},
    )
    .await
    .expect("backup");
    let backup = out.backup.expect("backup");
    let local = root.join("local-copy.tar.gz");
    let size = deploy::download(&target(port, PASSWORD, Some(fp)), &backup.backup, &local)
        .await
        .expect("download");
    assert_eq!(size, backup.size);
    assert_eq!(std::fs::metadata(&local).expect("meta").len(), size);
    let _ = std::fs::remove_dir_all(&root);
}

#[tokio::test]
async fn wrong_password_changed_key_and_install_errors() {
    let root = temp_root();
    let port = start_server(root.clone()).await;

    let e = deploy::run(&target(port, "wrong", None), Action::Status, None, |_| {})
        .await
        .expect_err("password");
    assert_eq!(e.kind, CoreErrorKind::SshAuth);

    let fake = "SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA".to_owned();
    let e = deploy::run(
        &target(port, PASSWORD, Some(fake)),
        Action::Status,
        None,
        |_| {},
    )
    .await
    .expect_err("key");
    assert_eq!(e.kind, CoreErrorKind::HostKeyChanged);

    // The server is not installed: a script error with the step.
    let e = deploy::run(&target(port, PASSWORD, None), Action::Update, None, |_| {})
        .await
        .expect_err("not installed");
    assert_eq!(e.kind, CoreErrorKind::Install);
    assert!(e.message.starts_with("check:"), "{}", e.message);

    // An unknown setting does not go to the server.
    let mut opts = InstallOptions::simple("a.org");
    opts.settings = vec![("KOKSHA_DOMAIN".into(), "x".into())];
    let e = deploy::run(
        &target(port, PASSWORD, None),
        Action::Install,
        Some(opts),
        |_| {},
    )
    .await
    .expect_err("setting");
    assert_eq!(e.kind, CoreErrorKind::Install);
    let _ = std::fs::remove_dir_all(&root);
}
