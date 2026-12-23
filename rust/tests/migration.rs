//! Restoring and moving an account (spec 09) through real servers in the same process: the recovery
//! phrase, moving to another server, restoring on the backup server when the home one is gone.
//!
//! The client reaches servers over HTTP, servers reach each other through [`Net`] (a request goes
//! straight to the router of the needed server).

use std::collections::{HashMap, HashSet};
use std::future::Future;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use axum::Router;
use axum::body::Body;
use axum::http::Request;
use futures_util::StreamExt;
use koksha_core::account::{
    self, LoginInput, RegisterInput, RestoreSecret, RestoreSecretKind, ServerChoice, Session,
};
use koksha_core::client::Client;
use koksha_core::error::{CoreErrorKind, ErrorCode};
use koksha_server::config::Config;
use koksha_server::federation::transport::{BoxFuture, InStream, OutRequest, Transport};
use koksha_server::storage::Storage;
use koksha_server::{AppState, api};
use tower::ServiceExt;

const PASSWORD: &str = "a test password";
const NEW_PASSWORD: &str = "a new test password";

/// In-memory servers by host name (the domain and `127.0.0.1:port` are the same server).
#[derive(Clone, Default)]
struct Net {
    hosts: Arc<Mutex<HashMap<String, Router>>>,
    offline: Arc<Mutex<HashSet<String>>>,
}

impl Net {
    fn set_online(&self, host: &str, online: bool) {
        let mut off = self.offline.lock().expect("net");
        if online {
            off.remove(host);
        } else {
            off.insert(host.into());
        }
    }
}

impl Transport for Net {
    fn stream(&self, req: OutRequest) -> BoxFuture<'_, Result<InStream, String>> {
        Box::pin(async move {
            let rest = req
                .url
                .strip_prefix("https://")
                .or_else(|| req.url.strip_prefix("http://"))
                .ok_or("unknown scheme")?;
            let (host, path) = rest
                .split_once('/')
                .map_or((rest, "/".to_owned()), |(h, p)| (h, format!("/{p}")));
            if self.offline.lock().expect("net").contains(host) {
                return Err(format!("{host}: connection failed"));
            }
            let app = self
                .hosts
                .lock()
                .expect("net")
                .get(host)
                .cloned()
                .ok_or("no such host")?;
            let mut builder = Request::builder().method(req.method).uri(path);
            for (k, v) in req.headers {
                builder = builder.header(k, v);
            }
            let res = app
                .oneshot(builder.body(Body::from(req.body)).expect("request"))
                .await
                .unwrap_or_else(|never| match never {});
            let status = res.status().as_u16();
            // Clients need `http://127.0.0.1:port`, while servers accept plain HTTP only at the
            // domain itself.
            if req.url.ends_with("/.well-known/koksha") {
                let bytes = axum::body::to_bytes(res.into_body(), 1 << 20)
                    .await
                    .map_err(|e| e.to_string())?;
                let mut info: serde_json::Value =
                    serde_json::from_slice(&bytes).map_err(|e| e.to_string())?;
                info["api"] = format!("http://{host}").into();
                let body = Ok(axum::body::Bytes::from(info.to_string()));
                return Ok(InStream {
                    status,
                    body: Box::pin(futures_util::stream::iter([body])),
                });
            }
            let body = res
                .into_body()
                .into_data_stream()
                .map(|c| c.map_err(|e| e.to_string()));
            Ok(InStream {
                status,
                body: Box::pin(body),
            })
        })
    }
}

struct TestServer {
    base: String,
    domain: String,
    state: AppState,
}

async fn server(net: &Net, domain: &str) -> TestServer {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let host = listener.local_addr().expect("addr").to_string();
    let base = format!("http://{host}");
    let mut config = Config::for_tests(std::env::temp_dir());
    config.domain = domain.into();
    config.public_url = base.clone();
    let state = AppState::with_transport(
        config,
        Storage::in_memory().expect("storage"),
        Arc::new(net.clone()),
    )
    .expect("state");
    let app = api::router(state.clone());
    {
        let mut hosts = net.hosts.lock().expect("net");
        hosts.insert(domain.into(), app.clone());
        hosts.insert(host, app.clone());
    }
    tokio::spawn(async move { axum::serve(listener, app).await });
    TestServer {
        base,
        domain: domain.into(),
        state,
    }
}

async fn choice(s: &TestServer) -> ServerChoice {
    account::resolve_server(&s.base).await.expect("server")
}

async fn register(s: &TestServer, name: &str) -> Session {
    account::register(RegisterInput {
        server: choice(s).await,
        username: name.into(),
        password: PASSWORD.into(),
        invite: None,
        device_name: "Test".into(),
    })
    .await
    .expect("register")
}

async fn login(
    s: &TestServer,
    name: &str,
    password: &str,
) -> Result<Session, koksha_core::error::CoreError> {
    account::login(LoginInput {
        login: name.into(),
        password: password.into(),
        server: Some(s.base.clone()),
        device_name: "Test".into(),
    })
    .await
}

/// Waits until `check` returns a value (up to 10 s).
async fn eventually<T, F, Fut>(what: &str, mut check: F) -> T
where
    F: FnMut() -> Fut,
    Fut: Future<Output = Option<T>>,
{
    for _ in 0..200 {
        if let Some(v) = check().await {
            return v;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    panic!("timed out: {what}");
}

/// Anna and Boris are contacts of each other.
async fn befriend(anna: &Session, boris: &Session) -> Client {
    let a = Client::in_memory(anna).expect("anna");
    let b = Client::in_memory(boris).expect("boris");
    a.request_contact(&boris.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        b.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    b.accept_request(&req.id).await.expect("accept");
    b
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn new_password_by_recovery_phrase() {
    let net = Net::default();
    let a = server(&net, "a.test").await;
    let anna = register(&a, "anna").await;
    assert!(
        !account::account_status(&anna)
            .await
            .expect("status")
            .recovery
    );

    // Wrong password: no phrase is given.
    let e = account::enable_recovery(&anna, "wrong")
        .await
        .expect_err("wrong password");
    assert_eq!(e.kind, CoreErrorKind::Api);
    let phrase = account::enable_recovery(&anna, PASSWORD)
        .await
        .expect("phrase");
    assert_eq!(phrase.split_whitespace().count(), 12);
    assert!(
        account::account_status(&anna)
            .await
            .expect("status")
            .recovery
    );

    // Case and extra spaces in the phrase do not matter.
    let messy = format!("  {}  ", phrase.to_uppercase().replace(' ', "   "));
    let back =
        account::recover_with_phrase("anna", Some(a.base.clone()), &messy, NEW_PASSWORD, "Test")
            .await
            .expect("recover");
    assert_eq!(back.address, anna.address);
    assert_eq!(back.identity_key, anna.identity_key);
    login(&a, "anna", NEW_PASSWORD).await.expect("new password");
    assert!(login(&a, "anna", PASSWORD).await.is_err());

    // Someone else's phrase does not work.
    let other = koksha_core::crypto::new_phrase();
    assert!(
        account::recover_with_phrase("anna", Some(a.base.clone()), &other, PASSWORD, "Test")
            .await
            .is_err()
    );
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn move_to_another_server() {
    let net = Net::default();
    let a = server(&net, "a.test").await;
    let b = server(&net, "b.test").await;
    let anna = register(&a, "anna").await;
    let boris = register(&a, "boris").await;
    let boris_client = befriend(&anna, &boris).await;

    let out = account::move_to(&anna, choice(&b).await, "anna", PASSWORD, None, "Test")
        .await
        .expect("move");
    assert_eq!(out.session.address, "anna@b.test");
    assert_eq!(out.session.identity_key, anna.identity_key);
    assert!(out.old_server_notified);

    // The old address answers "moved" and names the new one.
    let e = account::account_status(&anna).await.expect_err("gone");
    assert_eq!(e.api_code, Some(ErrorCode::Gone));
    assert_eq!(e.moved_to.as_deref(), Some("anna@b.test"));
    let e = login(&a, "anna", PASSWORD).await.expect_err("gone");
    assert_eq!(e.api_code, Some(ErrorCode::Gone));

    // Boris has the new address in contacts.
    eventually("new address at Boris", || async {
        let c = boris_client.contacts().await.ok()?;
        c.contacts
            .iter()
            .any(|p| p.address == "anna@b.test")
            .then_some(())
    })
    .await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn restore_on_backup_server_when_home_is_gone() {
    let net = Net::default();
    let a = server(&net, "a.test").await;
    let b = server(&net, "b.test").await;
    let anna = register(&a, "anna").await;
    let boris = register(&a, "boris").await;
    befriend(&anna, &boris).await;
    let phrase = account::enable_recovery(&anna, PASSWORD)
        .await
        .expect("phrase");

    account::set_backup_server(&anna, Some(b.domain.clone()))
        .await
        .expect("backup server");
    account::backup_account_data(&anna).await.expect("data");
    api::sync_mirrors(&a.state).await;
    let st = account::account_status(&anna).await.expect("status");
    assert_eq!(st.backup_server.as_deref(), Some("b.test"));
    assert!(st.backup_synced_at.is_some());

    // The home server is gone.
    net.set_online(&a.domain, false);

    // A wrong password does not work.
    let wrong = RestoreSecret {
        kind: RestoreSecretKind::Password,
        secret: "wrong".into(),
    };
    assert!(
        account::restore_on(
            choice(&b).await,
            "anna@a.test",
            wrong,
            "anna",
            NEW_PASSWORD,
            "Test"
        )
        .await
        .is_err()
    );

    let secret = RestoreSecret {
        kind: RestoreSecretKind::Phrase,
        secret: phrase,
    };
    let new = account::restore_on(
        choice(&b).await,
        "anna@a.test",
        secret,
        "anna",
        NEW_PASSWORD,
        "Test",
    )
    .await
    .expect("restore");
    assert_eq!(new.address, "anna@b.test");
    assert_eq!(new.identity_key, anna.identity_key);
    login(&b, "anna", NEW_PASSWORD).await.expect("login on b");

    // The copy on the backup server is deleted: it cannot be restored a second time.
    let again = RestoreSecret {
        kind: RestoreSecretKind::Password,
        secret: PASSWORD.into(),
    };
    assert!(
        account::restore_on(
            choice(&b).await,
            "anna@a.test",
            again,
            "anna2",
            NEW_PASSWORD,
            "Test"
        )
        .await
        .is_err()
    );
}
