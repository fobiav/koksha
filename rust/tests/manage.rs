//! Management and people: a personal invite, a request with a message, deleting chats, the right to
//! invite and suggestions, who has read, shared settings.

use std::future::Future;
use std::time::Duration;

use koksha_core::account::{self, NameStyle, Names, RegisterInput, Session};
use koksha_core::client::{Client, SendOptions, TimelineItem};
use koksha_proto::room::Role;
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
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    let app = api::router(state);
    tokio::spawn(async move { axum::serve(listener, app).await });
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

async fn find_item(
    c: &Client,
    room: &str,
    pred: impl Fn(&TimelineItem) -> bool,
) -> Option<TimelineItem> {
    c.timeline(room, None)
        .await
        .ok()?
        .items
        .into_iter()
        .find(|i| pred(i))
}

async fn person(base: &str, name: &str) -> (Session, Client) {
    let s = register(base, name).await;
    let c = Client::in_memory(&s).expect(name);
    c.start();
    (s, c)
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn personal_invite_and_delete_chat() {
    let base = server().await;
    let (anna_s, anna) = person(&base, "anna").await;
    let (boris_s, boris) = person(&base, "boris").await;

    let link = anna.personal_invite(false).await.expect("invite");
    let parsed = account::parse_invite(&link.link).expect("parse");
    assert_eq!(parsed.from.as_deref(), Some(anna_s.address.as_str()));
    assert_eq!(
        anna.personal_invite(false).await.expect("same").code,
        link.code
    );
    // One-time links lead to the same place.
    let once = anna.add_one_time_invite().await.expect("one-time");
    let parsed = account::parse_invite(&once.link).expect("parse");
    assert_eq!(parsed.invite, once.code);
    let unused = anna.one_time_invites().await.expect("list");
    assert_eq!(unused.len(), 1);
    assert_eq!(unused[0], once);
    anna.delete_one_time_invite(&once.code)
        .await
        .expect("delete");
    assert!(anna.one_time_invites().await.expect("list").is_empty());
    // By a personal invite people become contacts at once, without an answer.
    assert!(
        boris
            .request_contact(&anna_s.address, None, Some(link.code))
            .await
            .expect("request")
    );
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    let opts = SendOptions {
        spoiler: true,
        ..SendOptions::default()
    };
    let path = std::env::temp_dir().join(format!("koksha-spoiler-{}.txt", std::process::id()));
    std::fs::write(&path, "secret").expect("write");
    let file = anna.upload_file(&path).await.expect("upload");
    let _ = std::fs::remove_file(&path);
    anna.send_message(&dm, "hello", None, None, vec![file], opts)
        .expect("send");
    let got = eventually("message at Boris", || {
        find_item(&boris, &dm, |i| i.text == "hello")
    })
    .await;
    assert!(got.spoiler);

    // For myself: my side is empty, the other person still has everything.
    anna.delete_chat_for_me(&dm).await.expect("delete mine");
    assert!(
        find_item(&boris, &dm, |i| i.text == "hello")
            .await
            .is_some()
    );
    boris
        .send_message(&dm, "more", None, None, vec![], SendOptions::default())
        .expect("send");
    eventually("the chat came back", || {
        find_item(&anna, &dm, |i| i.text == "more")
    })
    .await;
    assert!(find_item(&anna, &dm, |i| i.text == "hello").await.is_none());

    // For both: only with the password.
    assert!(anna.delete_chat_for_all(&dm, [0; 32]).await.is_err());
    let auth = account::current_auth_secret(&anna_s, PASSWORD)
        .await
        .expect("auth");
    anna.delete_chat_for_all(&dm, auth)
        .await
        .expect("delete all");
    eventually("the chat is gone at Boris", || async {
        let rooms = boris.rooms().ok()?;
        rooms.iter().all(|r| r.room_id != dm).then_some(())
    })
    .await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn rights_proposals_and_readers() {
    let base = server().await;
    let (anna_s, anna) = person(&base, "anna").await;
    let (boris_s, boris) = person(&base, "boris").await;
    let (vera_s, vera) = person(&base, "vera").await;
    let code = anna.personal_invite(false).await.expect("invite").code;
    boris
        .request_contact(&anna_s.address, None, Some(code.clone()))
        .await
        .expect("boris");
    boris
        .request_contact(&vera_s.address, Some("this is Boris".into()), None)
        .await
        .expect("vera");
    let req = eventually("request to Vera", || async {
        vera.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    assert_eq!(req.note.as_deref(), Some("this is Boris"));
    vera.accept_request(&req.id).await.expect("accept");

    let group = anna.create_space("Server").await.expect("space");
    let link = anna.space_invite(&group, false, false).await.expect("link");
    boris
        .join_space(&group, &link.code, None)
        .await
        .expect("join");
    let my = |c: &Client| {
        let mut spaces = c.spaces().ok()?.into_iter();
        spaces.find(|s| s.space.room_id == group)
    };
    eventually("server at Boris", || async { my(&boris) }).await;

    // Boris suggests Vera, Anna sees it and accepts.
    boris
        .propose_member(&group, &vera_s.address)
        .await
        .expect("propose");
    let list = eventually("suggestion at Anna", || async {
        let l = anna.proposals(&group).await.ok()?;
        (!l.is_empty()).then_some(l)
    })
    .await;
    assert_eq!(list[0].address, vera_s.address);
    assert_eq!(list[0].by, boris_s.address);
    anna.answer_proposal(&group, &vera_s.address, true)
        .await
        .expect("answer");
    // Accepting adds nobody without their consent: Vera joins by the invite.
    assert!(my(&vera).is_none());
    vera.join_space(&group, &link.code, None)
        .await
        .expect("join");
    eventually("server at Vera", || async { my(&vera) }).await;

    anna.set_role(&group, &boris_s.address, Role::Admin)
        .await
        .expect("role");
    let members = anna.members(&group).await.expect("members");
    let b = members
        .iter()
        .find(|m| m.address == boris_s.address)
        .expect("boris");
    assert_eq!(b.role, Role::Admin);

    // Who has read: in a server channel.
    let group = my(&anna).expect("space").channels[0].room_id.clone();
    anna.send_message(
        &group,
        "read this",
        None,
        None,
        vec![],
        SendOptions::default(),
    )
    .expect("send");
    let msg = eventually("message at Boris", || {
        find_item(&boris, &group, |i| i.text == "read this")
    })
    .await;
    boris.mark_read(&group, &msg.id).await.expect("read");
    let readers = eventually("Boris has read", || async {
        let l = anna.readers(&group, &msg.id).await.ok()?;
        (!l.is_empty()).then_some(l)
    })
    .await;
    assert_eq!(readers.len(), 1);
    assert_eq!(readers[0].address, boris_s.address);
    assert!(readers[0].at.is_some());

    // Forwarded without the author.
    let sent = anna.forward_messages(&group, vec![msg.id.clone()], true);
    assert_eq!(sent.expect("forward"), 1);
    let fwd = eventually("forwarded", || {
        find_item(&boris, &group, |i| i.forwarded.is_some())
    })
    .await;
    assert_eq!(fwd.forwarded.expect("fwd").from, "");
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn own_profile_and_synced_settings() {
    let base = server().await;
    let (anna_s, anna) = person(&base, "anna").await;
    let (_, boris) = person(&base, "boris").await;

    account::set_name_color(&anna_s, Some("#ff8800".into()))
        .await
        .expect("color");
    let before = account::my_profile(&anna_s).await.expect("profile").names;
    assert_eq!(before.style, NameStyle::Nickname);
    assert_eq!(before.nickname, anna_s.display_name);
    let names = Names {
        nickname: "fox 🦊".into(),
        first: "Anna".into(),
        last: "Élodie".into(),
        style: NameStyle::Between,
    };
    let renamed = account::set_names(&anna_s, &names).await.expect("names");
    assert_eq!(renamed.display_name, "Anna \"fox 🦊\" Élodie");
    account::set_discoverable(&anna_s, true)
        .await
        .expect("find");
    let p = account::my_profile(&anna_s).await.expect("profile");
    assert_eq!(p.color.as_deref(), Some("#ff8800"));
    assert_eq!(p.names, names);
    let found = boris.search_people("élodie").await.expect("search");
    assert_eq!(found.len(), 1);
    assert_eq!(found[0].color.as_deref(), Some("#ff8800"));
    assert_eq!(found[0].display_name, renamed.display_name);

    anna.set_client_pref("gender", Some("f".into()))
        .await
        .expect("pref");
    assert_eq!(anna.client_pref("gender").as_deref(), Some("f"));
    anna.set_local_value("draft", "draft").expect("local");
    assert_eq!(
        anna.local_value("draft").expect("local").as_deref(),
        Some("draft")
    );
    assert!(anna.server_ping().await.is_ok());
    // Without a list of admins the first person of the server sees the load.
    assert!(anna.server_load().await.expect("load").mem_total > 0);
    assert!(boris.server_load().await.is_err(), "not a server admin");
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn deleted_account_with_and_without_messages() {
    let base = server().await;
    let (anna_s, anna) = person(&base, "anna").await;
    for (name, erase) in [("boris", false), ("clara", true)] {
        let (session, other) = person(&base, name).await;
        let invite = anna.personal_invite(false).await.expect("invite");
        other
            .request_contact(&anna_s.address, None, Some(invite.code))
            .await
            .expect("contact");
        let room = other.open_dm(&anna_s.address).await.expect("dm");
        eventually("an opened chat is empty for the other person", || async {
            anna.room(&room).ok().flatten().filter(|r| r.unused)
        })
        .await;
        other
            .send_message(&room, "hello", None, None, vec![], SendOptions::default())
            .expect("send");
        eventually("message arrives", || {
            find_item(&anna, &room, |i| i.text == "hello")
        })
        .await;

        let wrong = account::delete_account(&session, "not the password", erase).await;
        assert!(wrong.is_err());
        account::delete_account(&session, PASSWORD, erase)
            .await
            .expect("delete");
        anna.set_deleted_name("Nobody".into());
        let item = eventually("the chat is marked", || async {
            anna.room(&room).ok().flatten().filter(|r| r.peer_deleted)
        })
        .await;
        assert_eq!(item.title, "Nobody");
        eventually("messages stay or go", || async {
            let left = find_item(&anna, &room, |i| i.text == "hello")
                .await
                .is_some();
            (left != erase).then_some(())
        })
        .await;
        let item = anna.room(&room).expect("room").expect("still here");
        assert_eq!(item.unused, erase, "a chat with nothing left is not listed");
    }
    assert!(account::account_status(&anna_s).await.is_ok());
}
