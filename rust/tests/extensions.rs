//! Extensions through a real server: publishing, installing, helpers, updates, withdrawal.

use koksha_core::account::{self, RegisterInput, Session};
use koksha_core::client::Client;
use koksha_core::ext::Extensions;
use koksha_server::config::Config;
use koksha_server::storage::Storage;
use koksha_server::{AppState, api};

async fn server() -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let base = format!("http://{}", listener.local_addr().expect("addr"));
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = base.clone();
    config.admins = vec!["chief".into()];
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    let app = api::router(state);
    tokio::spawn(async move { axum::serve(listener, app).await });
    base
}

async fn person(base: &str, name: &str) -> Client {
    let server = account::resolve_server(base).await.expect("server");
    let session: Session = account::register(RegisterInput {
        server,
        username: name.into(),
        password: "a test password".into(),
        invite: None,
        device_name: "Test".into(),
    })
    .await
    .expect("register");
    Client::in_memory(&session).expect("client")
}

fn clown(version: &str, permissions: &str) -> String {
    format!(
        r#"/* koksha-extension
{{"api": 1, "id": "clown", "name": {{"en": "Clown", "ru": "Клоун"}}, "version": "{version}",
"description": "Laughs", "icon": "🤡", "permissions": [{permissions}]}}
*/
koksha.app(() => {{}})"#
    )
}

async fn install(c: &Client, ext: &Extensions, owner: &str) -> Result<String, String> {
    let known = ext.known(owner, "clown");
    let offer = c.extension_offer(owner, "clown", &known).await;
    let offer = offer.map_err(|e| e.message)?;
    ext.install(&offer.source, Some(&offer.publisher))
        .map_err(|e| e.message)
}

#[tokio::test(flavor = "multi_thread")]
async fn extensions_are_shared_through_the_server() {
    let base = server().await;
    let anna = person(&base, "anna").await;
    let boris = person(&base, "boris").await;
    let chief = person(&base, "chief").await;
    let dir = std::env::temp_dir().join(format!("koksha-ext-{}", std::process::id()));
    std::fs::remove_dir_all(&dir).ok();
    let ext = Extensions::open(&dir, "ru");
    let id = format!("{}/clown", anna.me());
    let item = || ext.list().into_iter().find(|i| i.id == id).expect("item");

    let list = boris.extension_catalogue().await.expect("list");
    assert!(list.expect("there is a catalogue").is_empty());
    let first = clown("1.0.0", r#""look""#);
    let e = boris.publish_extension(&first, anna.me()).await;
    assert!(e.is_err(), "not a helper");
    anna.publish_extension(&first, anna.me())
        .await
        .expect("publishes");
    let list = boris
        .extension_catalogue()
        .await
        .expect("list")
        .expect("on");
    assert_eq!(list.len(), 1);
    assert_eq!(list[0].title.get("ru"), "Клоун");

    assert_eq!(install(&boris, &ext, anna.me()).await, Ok(id.clone()));
    assert!(!item().enabled, "installed is not allowed");
    ext.allow(&id, &item().manifest.consent()).expect("allows");
    assert!(item().running);
    let again = install(&boris, &ext, anna.me()).await;
    assert!(again.is_err(), "the same version");
    boris.check_extensions(&ext).await.expect("checks");
    assert_eq!(item().update, None);

    // Anna makes Boris a helper, and he publishes the next version.
    let helpers = [boris.me().to_owned()];
    anna.set_extension_helpers("clown", &helpers)
        .await
        .expect("helpers");
    boris
        .publish_extension(&clown("1.0.1", r#""look""#), anna.me())
        .await
        .expect("a helper publishes");
    boris.check_extensions(&ext).await.expect("checks");
    assert_eq!(item().update.as_deref(), Some("1.0.1"));
    assert_eq!(item().manifest.version, "1.0.0", "only the person updates");
    install(&boris, &ext, anna.me()).await.expect("updates");
    assert!(item().running && item().update.is_none(), "needs the same");

    // It wants more: waits for the person.
    anna.set_extension_helpers("clown", &[])
        .await
        .expect("no helpers");
    let more = clown("1.1.0", r#""look", "chat.read""#);
    let e = boris.publish_extension(&more, anna.me()).await;
    assert!(e.is_err(), "not a helper any more");
    anna.publish_extension(&more, anna.me())
        .await
        .expect("publishes");
    install(&boris, &ext, anna.me()).await.expect("updates");
    assert!(!item().running && !item().allowed);
    ext.allow(&id, &item().manifest.consent()).expect("allows");

    let e = boris.withdraw_extension(anna.me(), "clown").await;
    assert!(e.is_err(), "not an administrator");
    chief
        .withdraw_extension(anna.me(), "clown")
        .await
        .expect("withdraws");
    boris.check_extensions(&ext).await.expect("checks");
    assert!(item().withdrawn && !item().running);
    assert!(ext.enable(&id, true).is_err());
    let list = boris
        .extension_catalogue()
        .await
        .expect("list")
        .expect("on");
    assert!(list.is_empty());
    drop(ext);
    std::fs::remove_dir_all(&dir).ok();
}
