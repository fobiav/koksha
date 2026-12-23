//! Sign-up, login and logout of the core against a real Koksha server in the same process.

use koksha_core::account::{self, LoginInput, RegisterInput, ServerChoice, Session};
use koksha_core::error::{CoreErrorKind, ErrorCode};
use koksha_proto::discovery::RegistrationMode;
use koksha_server::config::Config;
use koksha_server::storage::Storage;
use koksha_server::{AppState, api};

/// Starts a server on a free port; returns its address `http://127.0.0.1:…`.
async fn server(tweak: impl FnOnce(&mut Config)) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let base = format!("http://{}", listener.local_addr().expect("addr"));
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = base.clone();
    tweak(&mut config);
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    tokio::spawn(async move { axum::serve(listener, api::router(state)).await });
    base
}

fn register_input(server: ServerChoice, name: &str) -> RegisterInput {
    RegisterInput {
        server,
        username: name.into(),
        password: "a very secret password".into(),
        invite: None,
        device_name: "Test".into(),
    }
}

fn login_input(base: &str, login: &str, password: &str) -> LoginInput {
    LoginInput {
        login: login.into(),
        password: password.into(),
        server: Some(base.into()),
        device_name: "Second".into(),
    }
}

async fn profile_devices(session: &Session) -> Vec<String> {
    let me: koksha_proto::account::MeResponse = reqwest_get(session, "api/v0/me").await;
    me.profile
        .devices
        .into_iter()
        .map(|d| d.device_id)
        .collect()
}

async fn reqwest_get<T: serde::de::DeserializeOwned>(session: &Session, path: &str) -> T {
    let url = url::Url::parse(&session.api_url)
        .and_then(|u| u.join(path))
        .expect("url");
    koksha_core::net::Http::shared()
        .get_json(url, Some(&session.token))
        .await
        .expect("get")
}

#[tokio::test(flavor = "multi_thread")]
async fn register_login_logout() {
    let base = server(|_| {}).await;
    let choice = account::resolve_server(&base).await.expect("resolve");
    assert_eq!(choice.domain, "test.local");
    assert_eq!(choice.registration, RegistrationMode::Open);
    assert_eq!(choice.api_url, format!("{base}/"));

    let first = account::register(register_input(choice.clone(), "Sergey"))
        .await
        .expect("register");
    assert_eq!(first.address, "sergey@test.local");

    let second = account::login(login_input(&base, "sergey", "a very secret password"))
        .await
        .expect("login");
    assert_eq!(
        second.identity_key, first.identity_key,
        "the identity key is restored from the copy"
    );
    assert_eq!(second.backup_key, first.backup_key);
    assert_ne!(second.device_id, first.device_id);
    let devices = profile_devices(&second).await;
    assert_eq!(devices, [first.device_id.clone(), second.device_id.clone()]);

    let err = account::login(login_input(&base, "sergey", "wrong"))
        .await
        .expect_err("wrong password");
    assert_eq!(err.api_code, Some(ErrorCode::Unauthorized));

    account::logout(&second).await.expect("logout");
    assert_eq!(profile_devices(&first).await, [first.device_id.as_str()]);
    // Logging out again with a closed session is not an error.
    account::logout(&second).await.expect("logout again");
}

#[tokio::test(flavor = "multi_thread")]
async fn invite_and_closed_servers() {
    let invite = server(|c| {
        c.registration = RegistrationMode::Invite;
        c.invite_code = Some("code".into());
    })
    .await;
    let choice = account::resolve_server(&invite).await.expect("resolve");
    assert_eq!(choice.registration, RegistrationMode::Invite);
    let err = account::register(register_input(choice.clone(), "anna"))
        .await
        .expect_err("no invite");
    assert_eq!(err.api_code, Some(ErrorCode::Forbidden));
    let mut with_code = register_input(choice, "anna");
    with_code.invite = Some(" code ".into());
    account::register(with_code).await.expect("with invite");

    let closed = server(|c| c.registration = RegistrationMode::Closed).await;
    let err = account::pick_server(&[closed.as_str()])
        .await
        .expect_err("closed");
    assert_eq!(err.kind, CoreErrorKind::RegistrationClosed);
    let picked = account::pick_server(&[closed.as_str(), invite.as_str()])
        .await
        .expect("pick");
    assert_eq!(picked.api_url, format!("{invite}/"));
}

#[tokio::test(flavor = "multi_thread")]
async fn bad_names_and_unreachable() {
    let base = server(|_| {}).await;
    let choice = account::resolve_server(&base).await.expect("resolve");
    let err = account::register(register_input(choice, "me"))
        .await
        .expect_err("bad name");
    assert_eq!(err.kind, CoreErrorKind::InvalidAddress);
    let err = account::resolve_server("http://127.0.0.1:9")
        .await
        .expect_err("down");
    assert_eq!(err.kind, CoreErrorKind::Network);
}

#[tokio::test(flavor = "multi_thread")]
async fn display_name_change_is_signed() {
    let base = server(|_| {}).await;
    let choice = account::resolve_server(&base).await.expect("server");
    let s = account::register(register_input(choice, "vera"))
        .await
        .expect("register");
    let s2 = account::set_display_name(&s, "  Vera Brown ")
        .await
        .expect("rename");
    assert_eq!(s2.display_name, "Vera Brown");
    assert_eq!(s2.token, s.token);
    let me: koksha_proto::account::MeResponse = reqwest_get(&s2, "api/v0/me").await;
    assert_eq!(me.profile.display_name, "Vera Brown");
    me.profile.verify().expect("profile signature");
    let err = account::set_display_name(&s, " ")
        .await
        .expect_err("empty name");
    assert_eq!(err.kind, CoreErrorKind::InvalidAddress);
}

#[tokio::test(flavor = "multi_thread")]
async fn new_account_is_discoverable_and_can_hide() {
    let base = server(|_| {}).await;
    let choice = account::resolve_server(&base).await.expect("server");
    let s = account::register(register_input(choice, "nika"))
        .await
        .expect("register");
    assert!(account::discoverable(&s).await.expect("read"));
    account::set_discoverable(&s, false).await.expect("hide");
    assert!(!account::discoverable(&s).await.expect("read"));
    let me: koksha_proto::account::MeResponse = reqwest_get(&s, "api/v0/me").await;
    assert_eq!(me.prefs["discoverable"], serde_json::Value::Bool(false));
}
