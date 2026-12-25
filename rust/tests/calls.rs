//! Calls between two clients through a real server: incoming call, joining, the call key over Olm,
//! declining, leaving.

use std::future::Future;
use std::time::Duration;

use koksha_core::account::{self, RegisterInput, Session};
use koksha_core::client::{Client, ClientUpdate, UpdateKind};
use koksha_server::config::Config;
use koksha_server::config::LivekitConfig;
use koksha_server::storage::Storage;
use koksha_server::{AppState, api};

async fn server() -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let base = format!("http://{}", listener.local_addr().expect("addr"));
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = base.clone();
    config.livekit = Some(LivekitConfig {
        url: "wss://lk.test".into(),
        key: "key".into(),
        secret: "secret".into(),
    });
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    tokio::spawn(async move { axum::serve(listener, api::router(state)).await });
    base
}

const PASSWORD: &str = "a test password";

async fn register(base: &str, name: &str) -> Session {
    let server = account::resolve_server(base).await.expect("server");
    account::register(RegisterInput {
        server,
        username: name.into(),
        password: PASSWORD.into(),
        invite: None,
        device_name: "Test".into(),
    })
    .await
    .expect("register")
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

/// Waits for a change of the needed kind.
async fn next_update(
    rx: &mut tokio::sync::broadcast::Receiver<ClientUpdate>,
    what: &str,
    pred: impl Fn(&ClientUpdate) -> bool,
) -> ClientUpdate {
    let deadline = tokio::time::Instant::now() + Duration::from_secs(10);
    loop {
        match tokio::time::timeout_at(deadline, rx.recv()).await {
            Ok(Ok(u)) if pred(&u) => return u,
            Ok(Ok(_)) | Ok(Err(tokio::sync::broadcast::error::RecvError::Lagged(_))) => {}
            _ => panic!("timed out: {what}"),
        }
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn call_ring_join_key_and_leave() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    anna.start();
    boris.start();
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");

    // Anna calls: Boris has an incoming call.
    let mut b_rx = boris.subscribe();
    let mut a_rx = anna.subscribe();
    let joined = anna.join_call(&dm).await.expect("join");
    assert_eq!(joined.url, "wss://lk.test");
    assert!(joined.call.members[0].me);
    let ring = next_update(&mut b_rx, "incoming call", |u| {
        u.kind == UpdateKind::Call && u.call.is_some()
    })
    .await;
    let call = ring.call.expect("call");
    assert_eq!(call.started_by, anna_s.address);
    assert!(!call.members.iter().any(|m| m.me));
    assert_eq!(boris.known_calls().len(), 1);

    // Boris answers, Anna (the keeper) sends him the key over Olm.
    boris.join_call(&dm).await.expect("boris join");
    next_update(&mut a_rx, "Boris in the call", |u| {
        u.kind == UpdateKind::Call && u.call.as_ref().is_some_and(|c| c.members.len() == 2)
    })
    .await;
    let key = vec![7u8; 32];
    anna.send_call_key(&dm, &call.call_id, key.clone(), 0, vec![])
        .await
        .expect("send key");
    let got = next_update(&mut b_rx, "call key", |u| u.kind == UpdateKind::CallKey).await;
    let got = got.call_key.expect("key");
    assert_eq!(got.key, key);
    assert_eq!(got.call_id, call.call_id);
    assert_eq!(got.sender, anna_s.address);
    anna.ping_call(&dm).await.expect("ping");
    // A stream asks how much of the channel of the server it may take.
    let mine = anna.call_stream(&dm, 60_000).await.expect("stream");
    assert_eq!(mine, Some(60_000));
    let shared = boris.call_stream(&dm, 60_000).await.expect("stream");
    assert_eq!(shared, Some(42_500));

    // Boris leaves, then Anna: the call has ended.
    boris.leave_call(&dm).await.expect("leave");
    anna.leave_call(&dm).await.expect("leave");
    next_update(&mut b_rx, "call ended", |u| {
        u.kind == UpdateKind::Call && u.call.is_none()
    })
    .await;
    assert!(anna.call(&dm).await.expect("call").is_none());

    // Declining: Boris does not answer and Anna learns it.
    let c = anna.join_call(&dm).await.expect("join again").call;
    boris.decline_call(&dm, &c.call_id).await.expect("decline");
    let d = next_update(&mut a_rx, "declined", |u| {
        u.kind == UpdateKind::CallDeclined
    })
    .await;
    assert_eq!(d.users, std::slice::from_ref(&boris_s.address));
    assert_eq!(d.call_id.as_deref(), Some(c.call_id.as_str()));
    anna.leave_call(&dm).await.expect("leave");
}
