//! The server on this computer: starting, sign-up by an invite code, stopping.

use koksha_core::account::{self, RegisterInput};
use koksha_core::host::{self, HostSettings};

fn free_port() -> u16 {
    std::net::TcpListener::bind("127.0.0.1:0")
        .and_then(|l| l.local_addr())
        .map(|a| a.port())
        .expect("port")
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn host_runs_and_accepts_invited_people() {
    let dir = std::env::temp_dir().join(format!("koksha-host-{}", std::process::id()));
    let info = host::start(HostSettings {
        data_dir: dir.display().to_string(),
        name: "Home".into(),
        domain: "Home.Lan".into(),
        port: free_port(),
        invite: String::new(),
        relay: None,
    })
    .await
    .expect("start");
    assert_eq!(info.domain, "home.lan");
    assert!(!info.invite.is_empty());
    let link = account::parse_invite(&info.invite_link).expect("the link can be parsed");
    assert_eq!(
        (link.server.as_str(), link.invite.as_str()),
        (info.url.as_str(), info.invite.as_str())
    );
    assert_eq!(host::status(), Some(info.clone()));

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
            applied = host::status().is_some_and(|i| i.invite == "new-code");
            if applied && account::resolve_server(&info.url).await.is_ok() {
                break;
            }
        }
        assert!(applied, "the new code works after the restart");
    } else {
        panic!("the first user is the administrator");
    }

    host::stop().await;
    assert_eq!(host::status(), None);
    assert!(account::resolve_server(&info.url).await.is_err());
    let _ = std::fs::remove_dir_all(dir);
}
