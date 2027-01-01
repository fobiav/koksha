//! The server on this computer: starting, sign-up by an invite code, stopping.

use futures_util::{SinkExt, StreamExt};
use koksha_core::account::{self, RegisterInput};
use koksha_core::error::CoreErrorKind;
use koksha_core::host::{self, HostSettings};
use tokio_tungstenite::tungstenite::Message;

fn settings(data_dir: &str, domain: &str, port: Option<u16>) -> HostSettings {
    HostSettings {
        data_dir: data_dir.to_owned(),
        name: "Home".into(),
        domain: domain.into(),
        port,
        invite: String::new(),
        relay: None,
    }
}

fn folder(name: &str) -> String {
    let dir = std::env::temp_dir().join(format!("koksha-{name}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    dir.display().to_string()
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn host_runs_and_accepts_invited_people() {
    let dir = folder("host");
    let info = host::start(settings(&dir, "Home.Lan", None))
        .await
        .expect("start");
    assert!(info.url.ends_with(&format!(":{}", info.port)));
    assert_eq!(info.domain, "home.lan");
    assert!(!info.invite.is_empty());
    let link = account::parse_invite(&info.invite_link).expect("the link can be parsed");
    assert_eq!(
        (link.server.as_str(), link.invite.as_str()),
        (info.url.as_str(), info.invite.as_str())
    );
    assert_eq!(host::status(&dir), Some(info.clone()));

    let server = account::resolve_server(&info.url).await.expect("server");
    assert_eq!(server.domain, "home.lan");
    let wrong = account::register(RegisterInput {
        server: server.clone(),
        username: "anna".into(),
        password: "a test password".into(),
        invite: Some("wrong".into()),
        device_name: "Test".into(),
    })
    .await;
    assert!(wrong.is_err());
    let anna = account::register(RegisterInput {
        server,
        username: "anna".into(),
        password: "a test password".into(),
        invite: Some(info.invite.clone()),
        device_name: "Test".into(),
    })
    .await
    .expect("register");
    assert_eq!(anna.address, "anna@home.lan");

    // Settings saved in the admin panel restart the server inside the program.
    let admin = koksha_core::client::Client::in_memory(&anna).expect("client");
    if admin.admin_settings().await.is_ok() {
        admin
            .set_admin_settings(vec![koksha_core::client::ServerSettingChange {
                key: "KOKSHA_INVITE_CODE".into(),
                value: Some("new-code".into()),
            }])
            .await
            .expect("settings");
        let mut applied = false;
        for _ in 0..50 {
            tokio::time::sleep(std::time::Duration::from_millis(100)).await;
            applied = host::status(&dir).is_some_and(|i| i.invite == "new-code");
            if applied && account::resolve_server(&info.url).await.is_ok() {
                break;
            }
        }
        assert!(applied, "the new code works after the restart");
    } else {
        panic!("the first user is the administrator");
    }

    host::stop(&dir).await;
    assert_eq!(host::status(&dir), None);
    assert!(account::resolve_server(&info.url).await.is_err());
    let _ = std::fs::remove_dir_all(dir);
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn several_hosts_and_a_taken_port() {
    let (one, two) = (folder("host-one"), folder("host-two"));
    let first = host::start(settings(&one, "one.lan", None))
        .await
        .expect("one");
    let taken = host::start(settings(&two, "two.lan", Some(first.port)))
        .await
        .expect_err("the port is taken");
    assert_eq!(taken.kind, CoreErrorKind::PortTaken);
    assert_eq!(taken.message, first.port.to_string());
    let second = host::start(settings(&two, "two.lan", None))
        .await
        .expect("two");
    assert_ne!(first.port, second.port);

    // A client connected to the server does not keep it alive.
    let server = account::resolve_server(&second.url).await.expect("server");
    let anna = account::register(RegisterInput {
        server,
        username: "anna".into(),
        password: "a test password".into(),
        invite: Some(second.invite.clone()),
        device_name: "Test".into(),
    })
    .await
    .expect("register");
    let (mut stream, _) = tokio_tungstenite::connect_async(format!(
        "{}/api/v0/ws",
        second.url.replacen("http", "ws", 1)
    ))
    .await
    .expect("stream");
    let hello = serde_json::json!({ "t": "auth", "token": anna.token, "since": 0 });
    stream
        .send(Message::text(hello.to_string()))
        .await
        .expect("hello");
    let answer = stream.next().await.expect("answer").expect("answer");
    assert!(answer.is_text(), "{answer:?}");

    host::delete(&two).await.expect("delete");
    assert!(!std::path::Path::new(&two).exists());
    let end = async { while let Some(Ok(_)) = stream.next().await {} };
    tokio::time::timeout(std::time::Duration::from_secs(5), end)
        .await
        .expect("the stream ends");
    // Windows does not delete an open file, so nobody may hold the database.
    #[cfg(target_os = "linux")]
    assert!(!holds(&two).await, "the database is still open");

    assert!(host::status(&one).is_some(), "the other one goes on");
    host::delete(&one).await.expect("delete");
    // There is nothing to delete any more, and a folder of something else is not touched.
    host::delete(&one).await.expect("again");
    let other = folder("not-a-host");
    std::fs::create_dir_all(&other).expect("folder");
    host::delete(&other).await.expect("not a server");
    assert!(std::path::Path::new(&other).exists());
    let _ = std::fs::remove_dir_all(other);
}

/// Whether this process has files of the folder open, after a moment to close them.
#[cfg(target_os = "linux")]
async fn holds(dir: &str) -> bool {
    for _ in 0..20 {
        let open = std::fs::read_dir("/proc/self/fd")
            .expect("fd")
            .flatten()
            .filter_map(|f| std::fs::read_link(f.path()).ok())
            .any(|f| f.to_string_lossy().starts_with(dir));
        if !open {
            return false;
        }
        tokio::time::sleep(std::time::Duration::from_millis(100)).await;
    }
    true
}
