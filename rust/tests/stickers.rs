//! A Telegram sticker pack through a real server in the same process, with a Telegram of its own.

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};

use koksha_core::account::{self, RegisterInput};
use koksha_core::client::Client;
use koksha_server::config::Config;
use koksha_server::federation::transport::{BoxFuture, InStream, OutRequest, Transport};
use koksha_server::storage::Storage;
use koksha_server::{AppState, api, ratelimit};
use serde_json::json;

const PACK: usize = 120;
/// It is not found the first time.
const LOST: &str = "f90";

/// Telegram with one set.
#[derive(Clone, Default)]
struct Telegram {
    whole: Arc<AtomicBool>,
    asked: Arc<Mutex<HashMap<String, usize>>>,
}

impl Transport for Telegram {
    fn stream(&self, req: OutRequest) -> BoxFuture<'_, Result<InStream, String>> {
        let body = if req.url.contains("/getStickerSet") {
            let all: Vec<_> = (0..PACK)
                .map(|i| json!({ "file_id": format!("f{i}"), "file_unique_id": format!("u{i}"), "emoji": "🙂" }))
                .collect();
            json!({ "ok": true, "result": { "name": "Cats", "title": "Cats", "stickers": all } })
                .to_string()
        } else if let Some((_, id)) = req.url.split_once("/getFile?file_id=") {
            if id == LOST && !self.whole.load(Ordering::Relaxed) {
                json!({ "ok": false, "description": "no such file" }).to_string()
            } else {
                *self
                    .asked
                    .lock()
                    .expect("asked")
                    .entry(id.into())
                    .or_default() += 1;
                json!({ "ok": true, "result": { "file_path": id } }).to_string()
            }
        } else {
            format!("picture {}", req.url)
        };
        Box::pin(async move {
            Ok(InStream {
                status: 200,
                body: Box::pin(futures_util::stream::iter([Ok(body.into())])),
            })
        })
    }
}

#[tokio::test(flavor = "multi_thread")]
async fn an_interrupted_import_goes_on_and_a_large_pack_fits() {
    assert!(PACK as u32 >= ratelimit::UPLOAD.limit);
    let telegram = Telegram::default();
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = format!("http://{}", listener.local_addr().expect("addr"));
    config.telegram_token = Some("token".into());
    let base = config.public_url.clone();
    let storage = Storage::in_memory().expect("storage");
    let state =
        AppState::with_transport(config, storage, Arc::new(telegram.clone())).expect("state");
    tokio::spawn(async move { axum::serve(listener, api::router(state)).await });
    let session = account::register(RegisterInput {
        server: account::resolve_server(&base).await.expect("server"),
        username: "alice".into(),
        password: "a test password".into(),
        invite: None,
        device_name: "Test".into(),
    })
    .await
    .expect("register");
    let dir = std::env::temp_dir().join(format!("koksha-import-{}", std::process::id()));
    let alice = Client::open(&session, &dir).expect("client");

    let link = "https://t.me/addstickers/Cats";
    assert!(alice.import_telegram_pack(link).await.is_err());
    assert!(alice.sticker_packs().is_empty());
    let before = telegram.asked.lock().expect("asked").len();
    assert!(before >= 80, "{before} came");

    telegram.whole.store(true, Ordering::Relaxed);
    let pack = alice.import_telegram_pack(link).await.expect("the pack");
    let stickers = alice.sticker_pack(&pack).await.expect("opens").stickers;
    let names: Vec<_> = stickers.iter().map(|s| s.file.name.clone()).collect();
    let wanted: Vec<_> = (0..PACK).map(|i| format!("Cats-{i}.webp")).collect();
    assert_eq!(names, wanted, "in the order of the set");
    // Only those that were on the way when it stopped came twice.
    let asked = telegram.asked.lock().expect("asked");
    let twice = asked.values().filter(|n| **n > 1).count();
    assert!(twice <= 4, "{twice} came again");
}
