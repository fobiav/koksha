//! Two clients talking through a real server in the same process: contacts, direct chats, groups,
//! encryption, edits, reactions, deletion, files and reading history on a new device from the
//! backup of keys.

use std::future::Future;
use std::time::Duration;

use koksha_core::account::{self, LoginInput, RegisterInput, Session};
use koksha_core::client::{
    Client, ItemKind, LinkState, MentionGroup, MentionKind, P2pState, Report, ReportItem,
    ReportKind, ReportState, SecretState, SendOptions, SendState, ServerFileKind, StickerPackRef,
    TimelineItem, UpdateKind,
};
use koksha_server::config::Config;
use koksha_server::storage::Storage;
use koksha_server::{AppState, api};

async fn server() -> String {
    server_with_state().await.0
}

async fn server_with_state() -> (String, AppState) {
    server_with(|_| {}).await
}

async fn server_with(change: impl FnOnce(&mut Config)) -> (String, AppState) {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let base = format!("http://{}", listener.local_addr().expect("addr"));
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = base.clone();
    change(&mut config);
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    let app = api::router(state.clone());
    tokio::spawn(async move { axum::serve(listener, app).await });
    (base, state)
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

/// Waits until `check` returns a value (up to 30 s: test machines may be slow).
async fn eventually<T, F, Fut>(what: &str, mut check: F) -> T
where
    F: FnMut() -> Fut,
    Fut: Future<Output = Option<T>>,
{
    for _ in 0..600 {
        if let Some(v) = check().await {
            return v;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    panic!("timed out: {what}");
}

/// Starts a client and waits for the connection: device keys are already on the server.
async fn go_online(c: &Client) {
    let mut updates = c.subscribe();
    c.start();
    tokio::time::timeout(Duration::from_secs(20), async {
        while let Ok(u) = updates.recv().await {
            if u.connection == Some(LinkState::Online) {
                return;
            }
        }
    })
    .await
    .expect("the client did not connect");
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

/// A deleted message leaves nothing in the timeline.
async fn gone(c: &Client, room: &str, id: &str) -> Option<()> {
    let items = c.timeline(room, None).await.ok()?.items;
    items.iter().all(|i| i.id != id).then_some(())
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn encrypted_chat_between_two_people() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;

    // Contacts: a request and accepting it.
    assert!(
        !anna
            .request_contact(&boris_s.address, None, None)
            .await
            .expect("request")
    );
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    assert_eq!(req.person.address, anna_s.address);
    boris.accept_request(&req.id).await.expect("accept");
    let found = anna.search_people(&boris_s.address).await.expect("search");
    assert_eq!(found[0].address, boris_s.address);

    // Direct chat: a message arrives and is decrypted.
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    let mut updates = boris.subscribe();
    anna.send_message(&dm, "hello", None, None, vec![], Default::default())
        .expect("send");
    let hello = eventually("message at Boris", || {
        find_item(&boris, &dm, |i| {
            i.kind == ItemKind::Message && i.text == "hello"
        })
    })
    .await;
    assert_eq!(hello.sender, anna_s.address);
    // Notification about a new message: who and the text.
    let notice = eventually("notification", || {
        let mut found = None;
        while let Ok(u) = updates.try_recv() {
            if u.kind == UpdateKind::Message {
                found = Some(u);
            }
        }
        async move { found }
    })
    .await;
    assert_eq!(notice.room_id.as_deref(), Some(dm.as_str()));
    assert_eq!(notice.body.as_deref(), Some("hello"));
    let rooms = boris.rooms().expect("rooms");
    let row = rooms
        .iter()
        .find(|r| r.room_id == dm)
        .expect("dm in the list");
    assert_eq!(
        row.last.as_ref().and_then(|l| l.text.as_deref()),
        Some("hello")
    );

    // While a message is being sent it is in the timeline exactly once.
    for n in 0..5 {
        let text = format!("steady {n}");
        anna.send_message(&dm, &text, None, None, vec![], Default::default())
            .expect("send");
        eventually("message sent", || async {
            let items = anna.timeline(&dm, None).await.expect("timeline").items;
            let own: Vec<_> = items.iter().filter(|i| i.text == text).collect();
            assert_eq!(own.len(), 1, "{text}");
            (own[0].state == SendState::Sent).then_some(())
        })
        .await;
    }

    // Many deletions: gone at once for the one who deletes, together for the other.
    let steady = |items: Vec<TimelineItem>| -> Vec<String> {
        items
            .into_iter()
            .filter(|i| i.text.starts_with("steady"))
            .map(|i| i.id)
            .collect()
    };
    let ids = steady(anna.timeline(&dm, None).await.expect("timeline").items);
    eventually("all five at Boris", || async {
        (steady(boris.timeline(&dm, None).await.ok()?.items).len() == 5).then_some(())
    })
    .await;
    let mut seen = boris.subscribe();
    let (done, left) = tokio::join!(anna.delete_messages(&dm, ids.clone()), async {
        steady(anna.timeline(&dm, None).await.expect("timeline").items)
    });
    done.expect("delete");
    assert!(left.is_empty(), "{left:?}");
    // On a slow machine they may come in more than one piece.
    let mut told = Vec::new();
    eventually("deletion at Boris", || {
        while let Ok(u) = seen.try_recv() {
            if u.kind == UpdateKind::MessageDeleted {
                told.extend(u.body.iter().flat_map(|b| b.lines()).map(str::to_owned));
            }
        }
        let all = told.len() == 5;
        async move { all.then_some(()) }
    })
    .await;
    assert!(steady(boris.timeline(&dm, None).await.expect("timeline").items).is_empty());

    // A reply with a quote.
    boris
        .send_message(
            &dm,
            "hello to you",
            Some(hello.id.clone()),
            None,
            vec![],
            Default::default(),
        )
        .expect("reply");
    let reply = eventually("reply at Anna", || {
        find_item(&anna, &dm, |i| i.text == "hello to you")
    })
    .await;
    assert_eq!(reply.reply.and_then(|r| r.text).as_deref(), Some("hello"));

    // A reply quoting a part, markup and a spoiler.
    boris
        .send_message(
            &dm,
            "**yes** ||secret||",
            Some(hello.id.clone()),
            Some("hell".into()),
            vec![],
            Default::default(),
        )
        .expect("quote");
    let quoted = eventually("quote at Anna", || {
        find_item(&anna, &dm, |i| i.text == "**yes** ||secret||")
    })
    .await;
    let r = quoted.reply.expect("reply");
    assert!(r.quoted);
    assert_eq!(r.text.as_deref(), Some("hell"));
    assert!(quoted.spans[0].bold && quoted.spans[0].text == "yes");
    assert!(quoted.spans.last().is_some_and(|s| s.spoiler));
    let row = anna.rooms().expect("rooms");
    let last = row
        .iter()
        .find(|r| r.room_id == dm)
        .and_then(|r| r.last.clone());
    assert_eq!(last.and_then(|l| l.text).as_deref(), Some("yes ▒▒▒"));

    // Edit, reaction, deletion.
    anna.edit_message(&dm, &hello.id, "hello!")
        .await
        .expect("edit");
    eventually("edit at Boris", || {
        find_item(&boris, &dm, |i| {
            i.id == hello.id && i.text == "hello!" && i.edited
        })
    })
    .await;
    boris
        .toggle_reaction(&dm, &hello.id, "👍")
        .await
        .expect("react");
    // An edit and a reaction are not shown in the chat list by themselves.
    eventually("last message in the list", || {
        let last = boris
            .rooms()
            .ok()
            .and_then(|all| all.into_iter().find(|r| r.room_id == dm)?.last)
            .filter(|l| l.kind == ItemKind::Message && l.text.as_deref() == Some("yes ▒▒▒"));
        std::future::ready(last)
    })
    .await;
    eventually("reaction at Anna", || {
        find_item(&anna, &dm, |i| {
            i.id == hello.id
                && i.reactions
                    .first()
                    .is_some_and(|r| r.key == "👍" && r.count == 1 && !r.mine)
        })
    })
    .await;
    anna.delete_message(&dm, &hello.id).await.expect("redact");
    eventually("deletion at Boris", || gone(&boris, &dm, &hello.id)).await;
    let last = boris.room(&dm).expect("room").and_then(|r| r.last);
    assert!(last.is_none_or(|l| l.kind != ItemKind::Redacted));

    // A file: encrypted, downloaded, checked.
    let dir = std::env::temp_dir().join(format!("koksha-test-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("dir");
    let src = dir.join("höhle.png");
    std::fs::write(&src, b"\x89PNG not really").expect("write");
    let att = anna.upload_file(&src).await.expect("upload");
    assert_eq!(att.mime, "image/png");
    anna.send_message(&dm, "look", None, None, vec![att], Default::default())
        .expect("send file");
    let with_file = eventually("file at Boris", || {
        find_item(&boris, &dm, |i| {
            i.text == "look" && !i.attachments.is_empty()
        })
    })
    .await;
    let dest = dir.join("downloaded.png");
    boris
        .download_file(&with_file.attachments[0], &dest)
        .await
        .expect("download");
    assert_eq!(std::fs::read(&dest).expect("read"), b"\x89PNG not really");

    // A group.
    let group = anna
        .create_group("Friends", vec![boris_s.address.clone()])
        .await
        .expect("group");
    anna.send_message(&group, "hi all", None, None, vec![], Default::default())
        .expect("send");
    eventually("message in the group", || {
        find_item(&boris, &group, |i| i.text == "hi all")
    })
    .await;

    // Forwarding from a direct chat to a group: the original author is kept.
    let sent = boris
        .forward_messages(&group, vec![quoted.id.clone(), "$no-such".into()], false)
        .expect("forward");
    assert_eq!(sent, 1);
    let fwd = eventually("forwarded in the group", || {
        find_item(&anna, &group, |i| i.forwarded.is_some())
    })
    .await;
    let f = fwd.forwarded.expect("forwarded");
    assert_eq!(f.from, boris_s.address);
    assert_eq!(f.ts, quoted.ts);
    assert_eq!(fwd.text, "**yes** ||secret||");
    assert!(fwd.reply.is_none());
    let members = boris.members(&group).await.expect("members");
    assert_eq!(members.len(), 2);

    // Boris's new device reads the history from the backup of keys.
    boris.sync_key_backup().await.expect("backup");
    let boris2_s = account::login(LoginInput {
        login: "boris".into(),
        password: PASSWORD.into(),
        server: Some(base.clone()),
        device_name: "Second".into(),
    })
    .await
    .expect("login");
    let boris2 = Client::in_memory(&boris2_s).expect("boris2");
    go_online(&boris2).await;
    eventually("history on the new device", || {
        find_item(&boris2, &dm, |i| i.text == "look")
    })
    .await;
    eventually("own message on the new device", || {
        find_item(&boris2, &dm, |i| i.text == "hello to you" && i.mine)
    })
    .await;

    anna.stop();
    boris.stop();
    boris2.stop();
    let _ = std::fs::remove_dir_all(&dir);
}

#[tokio::test(flavor = "multi_thread")]
async fn a_device_without_the_key_asks_the_sender() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    let send = |room: &str, text: &str| {
        anna.send_message(room, text, None, None, vec![], Default::default())
            .expect("send")
    };
    send(&dm, "first");
    eventually("first at Boris", || {
        find_item(&boris, &dm, |i| i.text == "first")
    })
    .await;

    // Anna has just read the list of Boris's devices and does not know about the new one.
    let second_s = account::login(LoginInput {
        login: "boris".into(),
        password: PASSWORD.into(),
        server: Some(base.clone()),
        device_name: "Second".into(),
    })
    .await
    .expect("login");
    let second = Client::in_memory(&second_s).expect("second");
    go_online(&second).await;
    // A new room has a new session: its key is not in the backup the new device has read.
    let group = anna
        .create_group("Work", vec![boris_s.address.clone()])
        .await
        .expect("group");
    send(&group, "next");
    eventually("the message comes without a key", || {
        find_item(&second, &group, |i| i.kind == ItemKind::Waiting)
    })
    .await;
    eventually("the key is asked for and comes", || {
        find_item(&second, &group, |i| i.text == "next")
    })
    .await;

    anna.stop();
    boris.stop();
    second.stop();
}

#[tokio::test(flavor = "multi_thread")]
async fn chat_prefs_sync_between_devices() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let laptop = Client::in_memory(&anna_s).expect("laptop");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&laptop).await;
    go_online(&boris).await;
    laptop
        .request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = laptop.open_dm(&boris_s.address).await.expect("dm");
    let saved = laptop.create_group("Work", vec![]).await.expect("group");
    eventually("rooms", || async {
        (laptop.rooms().ok()?.len() >= 2).then_some(())
    })
    .await;

    laptop.set_pinned(&saved, true).await.expect("pin");
    laptop.set_muted(&dm, Some(0)).await.expect("mute");
    laptop
        .set_alias(&boris_s.address, Some("  Bo ".into()))
        .await
        .expect("alias");
    laptop
        .set_note(&boris_s.address, Some("brother".into()))
        .await
        .expect("note");
    laptop.set_marked_unread(&dm, true).await.expect("unread");
    laptop.set_no_rec(true).await.expect("no_rec");

    let rooms = laptop.rooms().expect("rooms");
    assert_eq!(rooms[0].room_id, saved);
    assert!(rooms[0].pinned);
    let row = rooms.iter().find(|r| r.room_id == dm).expect("dm");
    assert!(row.muted && row.marked_unread);
    assert_eq!(row.title, "Bo");

    // Search by name has not turned off: discoverable stayed next to enc.
    assert!(
        koksha_core::account::discoverable(&anna_s)
            .await
            .expect("discoverable")
    );

    boris
        .send_message(&dm, "unwanted", None, None, vec![], Default::default())
        .expect("send");
    let find = |items: Vec<TimelineItem>| items.into_iter().find(|i| i.text == "unwanted");
    let unwanted = eventually("message at Anna", || async {
        find(laptop.timeline(&dm, None).await.ok()?.items)
    })
    .await
    .id;

    // A second device of the same account gets everything from the server.
    let phone = Client::in_memory(&anna_s).expect("phone");
    go_online(&phone).await;
    let note = eventually("note on the phone", || async {
        let n = phone.person_note(&boris_s.address);
        n.note.is_some().then_some(n)
    })
    .await;
    assert_eq!(note.alias.as_deref(), Some("Bo"));
    assert_eq!(note.note.as_deref(), Some("brother"));
    assert!(phone.no_rec(), "the recording ban is shared by devices");

    // Deleted only for Anna: gone on both of her devices, Boris keeps it.
    // The "phone" has no key of that message, but it has the message.
    let on_phone = || async {
        let items = phone.timeline(&dm, None).await.ok()?.items;
        Some(items.iter().any(|i| i.id == unwanted))
    };
    eventually("message on the phone", || async {
        on_phone().await?.then_some(())
    })
    .await;
    laptop
        .dismiss_messages(vec![unwanted.clone()])
        .await
        .expect("dismiss");
    assert!(find(laptop.timeline(&dm, None).await.expect("timeline").items).is_none());
    let rooms = laptop.rooms().expect("rooms");
    let last = rooms.iter().find(|r| r.room_id == dm).expect("dm");
    assert_ne!(
        last.last.as_ref().and_then(|l| l.text.as_deref()),
        Some("unwanted")
    );
    eventually("deletion on the phone", || async {
        (!on_phone().await?).then_some(())
    })
    .await;
    assert!(find(boris.timeline(&dm, None).await.expect("timeline").items).is_some());

    // Unpinned on the laptop: the phone learns from the stream (`prefs`).
    laptop.set_pinned(&saved, false).await.expect("unpin");
    eventually("unpinning on the phone", || async {
        let rooms = phone.rooms().ok()?;
        rooms
            .iter()
            .find(|r| r.room_id == saved)
            .filter(|r| !r.pinned)
            .map(|_| ())
    })
    .await;
}

#[tokio::test(flavor = "multi_thread")]
async fn presence_status_and_read_receipts() {
    use koksha_core::client::{PresenceActivity, PrivacySettings, UserStatus};
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");

    // Boris is online: Anna learns from the stream or from the request when connecting.
    eventually("Boris online", || async {
        (anna.presence_of(&boris_s.address)?.activity == PresenceActivity::Online).then_some(())
    })
    .await;
    boris.set_idle(true);
    eventually("Boris sleeping", || async {
        (anna.presence_of(&boris_s.address)?.activity == PresenceActivity::Idle).then_some(())
    })
    .await;
    // A closed app only receives: offline until the person opens it.
    boris.set_away(true);
    eventually("Boris offline", || async {
        (anna.presence_of(&boris_s.address)?.activity == PresenceActivity::Offline).then_some(())
    })
    .await;
    boris.set_away(false);
    eventually("Boris sleeping again", || async {
        (anna.presence_of(&boris_s.address)?.activity == PresenceActivity::Idle).then_some(())
    })
    .await;
    boris
        .set_privacy(PrivacySettings {
            status: UserStatus::Busy,
            ..boris.privacy()
        })
        .await
        .expect("status");
    assert_eq!(boris.privacy().status, UserStatus::Busy);
    eventually("Boris busy", || async {
        (anna.presence_of(&boris_s.address)?.status == Some(UserStatus::Busy)).then_some(())
    })
    .await;

    // Read receipts: open ones are seen, hidden ones are not.
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    anna.send_message(&dm, "one", None, None, vec![], Default::default())
        .expect("send");
    let first = eventually("at Boris", || async {
        find_item(&boris, &dm, |i| i.text == "one").await
    })
    .await;
    // Only what came after the message: a list update of then would not do.
    tokio::time::sleep(Duration::from_millis(300)).await;
    let mut updates = anna.subscribe();
    boris.mark_read(&dm, &first.id).await.expect("read");
    eventually("two ticks", || async {
        find_item(&anna, &dm, |i| i.text == "one" && i.read).await
    })
    .await;
    // The list of chats is drawn anew too, with the ticks on the last message.
    let listed = tokio::time::timeout(Duration::from_secs(5), async {
        while let Ok(u) = updates.recv().await {
            if u.kind == UpdateKind::Rooms {
                return true;
            }
        }
        false
    })
    .await;
    assert_eq!(
        listed,
        Ok(true),
        "the list of chats learns about the receipt"
    );
    let rooms = anna.rooms().expect("rooms");
    let last = rooms
        .iter()
        .find(|r| r.room_id == dm)
        .and_then(|r| r.last.as_ref());
    assert!(last.is_some_and(|m| m.read), "the list shows it read");

    boris
        .set_privacy(PrivacySettings {
            receipts: false,
            ..boris.privacy()
        })
        .await
        .expect("hide");
    anna.send_message(&dm, "two", None, None, vec![], Default::default())
        .expect("send");
    let second = eventually("the second at Boris", || async {
        find_item(&boris, &dm, |i| i.text == "two").await
    })
    .await;
    boris.mark_read(&dm, &second.id).await.expect("read");
    tokio::time::sleep(Duration::from_millis(300)).await;
    let item = find_item(&anna, &dm, |i| i.text == "two")
        .await
        .expect("the second");
    assert!(!item.read, "a hidden receipt is not seen");
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn scheduled_silent_and_disappearing_messages() {
    use koksha_core::client::SendOptions;
    let (base, state) = server_with_state().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    let mut updates = boris.subscribe();

    // Silent: arrives but without a notification.
    let silent = SendOptions {
        silent: true,
        ttl: None,
        ..SendOptions::default()
    };
    anna.send_message(&dm, "quiet", None, None, vec![], silent)
        .expect("send");
    let quiet = eventually("quiet at Boris", || {
        find_item(&boris, &dm, |i| i.text == "quiet")
    })
    .await;
    assert!(quiet.silent);
    while let Ok(u) = updates.try_recv() {
        assert_ne!(u.kind, UpdateKind::Message, "a silent one does not notify");
    }

    // Scheduled: seen in the list, decrypted, goes out in time.
    let send_at = koksha_server::clock::now_ms() + 60_000;
    let item = anna
        .schedule_message(
            &dm,
            "later",
            None,
            None,
            vec![],
            SendOptions::default(),
            send_at,
        )
        .await
        .expect("schedule");
    assert_eq!(item.text.as_deref(), Some("later"));
    let list = anna.scheduled(Some(dm.clone())).await.expect("list");
    assert_eq!(list.len(), 1);
    assert_eq!(list[0].send_at, send_at);
    api::send_scheduled(&state, send_at).await;
    eventually("scheduled at Boris", || {
        find_item(&boris, &dm, |i| i.text == "later")
    })
    .await;
    assert!(anna.scheduled(None).await.expect("list").is_empty());

    // Cancelling a scheduled one.
    let other = anna
        .schedule_message(
            &dm,
            "not needed",
            None,
            None,
            vec![],
            SendOptions::default(),
            send_at,
        )
        .await
        .expect("schedule");
    anna.cancel_scheduled(&other.id, &dm).await.expect("cancel");
    assert!(anna.scheduled(None).await.expect("list").is_empty());

    // Disappearing: not allowed in a group, in a direct chat a timer after reading.
    let fire = SendOptions {
        silent: false,
        ttl: Some(10),
        ..SendOptions::default()
    };
    anna.send_message(&dm, "burns", None, None, vec![], fire.clone())
        .expect("send");
    let msg = eventually("disappearing at Boris", || {
        find_item(&boris, &dm, |i| i.text == "burns")
    })
    .await;
    assert_eq!(msg.ttl, Some(10));
    let rooms = boris.rooms().expect("rooms");
    let last = rooms
        .iter()
        .find(|r| r.room_id == dm)
        .and_then(|r| r.last.clone())
        .expect("last");
    assert!(last.disappearing);
    assert_eq!(last.text, None);
    assert_eq!(
        anna.forward_messages(&dm, vec![msg.id.clone()], false)
            .expect("fwd"),
        0
    );
    let expires = boris.message_viewed(&dm, &msg.id).await.expect("viewed");
    let again = find_item(&boris, &dm, |i| i.id == msg.id)
        .await
        .expect("item");
    assert_eq!(again.expires_at, Some(expires));
    api::expire_messages(&state, expires);
    for c in [&anna, &boris] {
        eventually("disappeared", || gone(c, &dm, &msg.id)).await;
    }
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn sticker_packs_and_stickers() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");

    let dir = std::env::temp_dir().join(format!("koksha-stickers-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("dir");
    let paths: Vec<String> = ["cat.png", "dog.webp"]
        .iter()
        .map(|n| {
            let p = dir.join(n);
            std::fs::write(&p, n.as_bytes()).expect("write");
            p.to_string_lossy().into_owned()
        })
        .collect();
    let bad = dir.join("big.png");
    std::fs::write(&bad, vec![0u8; 600 * 1024]).expect("write");
    assert!(
        anna.create_sticker_pack("Large", vec![bad.to_string_lossy().into_owned()])
            .await
            .is_err()
    );

    let pack = anna
        .create_sticker_pack("Animals", paths.clone())
        .await
        .expect("create");
    assert!(pack.own);
    assert_eq!(anna.sticker_packs(), vec![pack.clone()]);
    let full = anna.sticker_pack(&pack).await.expect("pack");
    assert_eq!(full.stickers.len(), 2);
    assert_eq!(full.pack.name, "Animals");

    // A sticker arrives, its pack can be added.
    anna.send_sticker(&dm, &pack, &full.stickers[0])
        .expect("send");
    let got = eventually("sticker at Boris", || {
        find_item(&boris, &dm, |i| i.sticker.is_some())
    })
    .await;
    let info = got.sticker.clone().expect("sticker");
    assert!(!info.added);
    assert!(!info.pack.own);
    assert_eq!(got.attachments.len(), 1);
    // The room list is updated by a separate event, slightly later than the timeline.
    eventually("sticker in the room list", || async {
        let rooms = boris.rooms().ok()?;
        let last = rooms.into_iter().find(|r| r.room_id == dm)?.last?;
        last.sticker.then_some(())
    })
    .await;
    let added = boris.add_sticker_pack(&info.pack).await.expect("add");
    assert!(!added.own);
    assert_eq!(boris.sticker_packs().len(), 1);
    let theirs = boris.sticker_pack(&added).await.expect("pack");
    assert_eq!(theirs.stickers.len(), 2);
    let again = find_item(&boris, &dm, |i| i.id == got.id)
        .await
        .expect("item");
    assert!(again.sticker.expect("sticker").added);

    // Editing an own pack: a new version in the same place.
    let edited = anna
        .edit_sticker_pack(&pack, "Animals 2", vec![full.stickers[1].clone()], vec![])
        .await
        .expect("edit");
    assert_ne!(edited.uri, pack.uri);
    assert_eq!(anna.sticker_packs(), vec![edited.clone()]);
    assert_eq!(
        anna.sticker_pack(&edited)
            .await
            .expect("pack")
            .stickers
            .len(),
        1
    );
    anna.remove_sticker_pack(&edited.uri).await.expect("remove");
    assert!(anna.sticker_packs().is_empty());

    // An own pack added back from a sent sticker is an own one again.
    let back = anna
        .add_sticker_pack(&StickerPackRef {
            own: false,
            ..edited.clone()
        })
        .await
        .expect("add back");
    assert!(back.own);

    // Deleted completely: the files are gone from the server, for others too.
    let other = anna
        .create_sticker_pack("Others", paths)
        .await
        .expect("another pack");
    anna.delete_sticker_pack(&back).await.expect("delete");
    assert_eq!(anna.sticker_packs(), vec![other.clone()]);
    assert!(anna.sticker_pack(&back).await.is_err());
    let left = anna.server_files().await.expect("files").files;
    let gone = &full.stickers[1].file.uri;
    assert!(left.iter().all(|f| f.uri != back.uri && f.uri != *gone));
    assert!(left.iter().any(|f| f.uri == other.uri));
    let _ = std::fs::remove_dir_all(&dir);
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn spaces_with_channels() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;

    // A server is created with two channels at once and is not in the chat list.
    let space = anna.create_space(" Friends ").await.expect("space");
    let spaces = anna.spaces().expect("spaces");
    assert_eq!(spaces.len(), 1);
    assert_eq!(spaces[0].space.title, "Friends");
    assert_eq!(spaces[0].channels.len(), 2);
    assert!(spaces[0].channels[1].channel.as_ref().expect("info").voice);
    assert!(
        anna.rooms()
            .expect("rooms")
            .iter()
            .all(|r| r.room_id != space)
    );

    // Invite by link: Boris is not a contact but joins by the code.
    let inv = anna
        .space_invite(&space, false, false)
        .await
        .expect("invite");
    let link = account::parse_invite(&inv.link).expect("link");
    let code = link.space.expect("space code");
    assert_eq!(code.space, space);
    boris
        .join_space(&code.space, &code.code, None)
        .await
        .expect("join");
    let general = eventually("channels at Boris", || async {
        let s = boris.spaces().ok()?;
        let s = s.first()?;
        (s.channels.len() == 2).then(|| s.channels[0].room_id.clone())
    })
    .await;

    // An invite to a person is a message with a card.
    let dm = anna
        .send_space_invite(&space, boris.me(), false)
        .await
        .expect("send the invite");
    eventually("invite at Boris", || {
        find_item(&boris, &dm, |i| {
            i.space_invite
                .as_ref()
                .is_some_and(|s| s.space == space && s.name == "Friends" && s.alone)
        })
    })
    .await;

    // A channel message is encrypted for all server members.
    boris
        .send_message(&general, "hi all", None, None, vec![], Default::default())
        .expect("send");
    eventually("channel message at Anna", || {
        find_item(&anna, &general, |i| {
            i.kind == ItemKind::Message && i.text == "hi all"
        })
    })
    .await;

    // A new channel appears for everyone; moving it changes the order.
    let news = anna
        .create_channel(&space, "news", false, false, vec![])
        .await
        .expect("channel");
    eventually("new channel at Boris", || async {
        let s = boris.spaces().ok()?;
        (s.first()?.channels.len() == 3).then_some(())
    })
    .await;
    anna.move_channel(&news, -1).await.expect("move");
    eventually("news on top at Boris", || async {
        let s = boris.spaces().ok()?;
        (s.first()?.channels.first()?.room_id == news).then_some(())
    })
    .await;
    // The move event is not seen in the timeline.
    let page = boris.timeline(&news, None).await.expect("timeline");
    assert!(page.items.iter().all(|i| i.kind != ItemKind::Unsupported));

    // An ordinary member cannot create a channel; after leaving the server disappears.
    assert!(
        boris
            .create_channel(&space, "mine", false, false, vec![])
            .await
            .is_err()
    );
    anna.set_channels_right(&space, &boris_s.address, true)
        .await
        .expect("right");
    boris.refresh_rooms().await.expect("rooms");
    assert!(boris.spaces().expect("spaces")[0].space.can_create_channels);
    boris
        .create_channel(&space, "mine", false, false, vec![])
        .await
        .expect("allowed");
    boris
        .remove_member(&space, &boris_s.address)
        .await
        .expect("leave");
    eventually("the server is gone at Boris", || async {
        boris.refresh_rooms().await.ok()?;
        boris.spaces().ok()?.is_empty().then_some(())
    })
    .await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn server_files_list_and_delete() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    go_online(&anna).await;
    let saved = anna.saved_room().await.expect("saved");

    let dir = std::env::temp_dir().join(format!("koksha-files-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("dir");
    let src = dir.join("report.pdf");
    std::fs::write(&src, b"%PDF not really").expect("write");
    let att = anna.upload_file(&src).await.expect("upload");
    anna.send_message(
        &saved,
        "",
        None,
        None,
        vec![att.clone()],
        Default::default(),
    )
    .expect("send");
    eventually("message sent", || {
        find_item(&anna, &saved, |i| {
            !i.attachments.is_empty() && i.state == SendState::Sent
        })
    })
    .await;
    // One more file the device knows nothing about.
    let orphan = anna.upload_file(&src.with_extension("bin")).await;
    assert!(orphan.is_err(), "no such file");
    std::fs::write(dir.join("x.bin"), b"orphan").expect("write");
    let orphan = anna.upload_file(&dir.join("x.bin")).await.expect("upload");

    let files = anna.server_files().await.expect("files");
    assert_eq!(files.files.len(), 2);
    assert_eq!(files.quota, Some(2 * 1024 * 1024 * 1024));
    assert_eq!(files.used, files.files.iter().map(|f| f.size).sum::<u64>());
    let known = files
        .files
        .iter()
        .find(|f| f.uri == att.uri)
        .expect("known");
    assert_eq!(known.name.as_deref(), Some("report.pdf"));
    assert_eq!(known.kind, ServerFileKind::Message);
    assert_eq!(known.room_id.as_deref(), Some(saved.as_str()));
    let unknown = files
        .files
        .iter()
        .find(|f| f.uri == orphan.uri)
        .expect("orphan");
    assert_eq!(unknown.kind, ServerFileKind::Unknown);
    assert!(unknown.name.is_none());

    anna.delete_server_files(&[orphan.uri.clone(), orphan.uri.clone()])
        .await
        .expect("delete");
    let files = anna.server_files().await.expect("files");
    assert_eq!(files.files.len(), 1);
    assert!(anna.download_file(&orphan, &dir.join("y")).await.is_err());
    let _ = std::fs::remove_dir_all(&dir);
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn birthday_and_common_groups() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;

    assert_eq!(account::birthday(&anna_s).await.expect("read"), None);
    assert!(
        account::set_birthday(&anna_s, Some("02-30".into()))
            .await
            .is_err()
    );
    account::set_birthday(&anna_s, Some("04-17".into()))
        .await
        .expect("set");
    assert_eq!(
        account::birthday(&anna_s).await.expect("read").as_deref(),
        Some("04-17")
    );
    let seen = boris.refresh_person(&anna_s.address).await.expect("person");
    assert_eq!(seen.birthday.as_deref(), Some("04-17"));

    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    assert!(
        anna.common_rooms(&boris_s.address)
            .await
            .expect("common")
            .is_empty()
    );
    let group = anna
        .create_group("Friends", vec![boris_s.address.clone()])
        .await
        .expect("group");
    let _ = anna.open_dm(&boris_s.address).await.expect("dm");
    let common = anna.common_rooms(&boris_s.address).await.expect("common");
    assert_eq!(common.len(), 1);
    assert_eq!(common[0].room_id, group);
    assert_eq!(common[0].title, "Friends");

    account::set_birthday(&anna_s, None).await.expect("remove");
    let seen = boris.refresh_person(&anna_s.address).await.expect("person");
    assert_eq!(seen.birthday, None);
}

#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn secret_chat_between_devices() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    // Device keys are published after connecting.
    tokio::time::sleep(Duration::from_millis(500)).await;

    let chat = anna.secret_open(&boris_s.address).await.expect("open");
    assert_eq!(anna.secret_chats()[0].state, SecretState::Outgoing);
    let invite = eventually("invitation at Boris", || async {
        boris.secret_chats().into_iter().find(|c| c.chat_id == chat)
    })
    .await;
    assert_eq!(invite.state, SecretState::Incoming);
    assert_eq!(invite.peer, anna_s.address);
    assert!(anna.secret_send(&chat, "early", None, None).await.is_err());

    boris.secret_accept(&chat).await.expect("accept");
    eventually("chat open at Anna", || async {
        (anna.secret_chats()[0].state == SecretState::Open).then_some(())
    })
    .await;

    anna.secret_send(&chat, "secret", Some(1), None)
        .await
        .expect("send");
    boris
        .secret_send(&chat, "got it", None, None)
        .await
        .expect("send");
    let got = eventually("message at Boris", || async {
        boris.secret_messages(&chat).into_iter().find(|m| !m.mine)
    })
    .await;
    assert_eq!(got.text, "secret");
    assert_eq!(got.ttl, Some(1));
    eventually("answer at Anna", || async {
        anna.secret_messages(&chat)
            .into_iter()
            .find(|m| !m.mine && m.text == "got it")
    })
    .await;

    // Disappearing: after viewing it is gone for both.
    boris.secret_viewed(&chat, &got.id).await.expect("viewed");
    eventually("disappeared at Anna", || async {
        (!anna
            .secret_messages(&chat)
            .iter()
            .any(|m| m.text == "secret"))
        .then_some(())
    })
    .await;
    assert!(
        !boris
            .secret_messages(&chat)
            .iter()
            .any(|m| m.text == "secret")
    );

    // Nothing is written to ordinary chats.
    for c in [&anna, &boris] {
        for room in c.rooms().expect("rooms") {
            let page = c.timeline(&room.room_id, None).await.expect("timeline");
            assert!(
                page.items
                    .iter()
                    .all(|i| i.text != "secret" && i.text != "got it")
            );
        }
    }

    // A file: encrypted, the recipient reads it into memory, after closing the chat it is not on
    // the server.
    let path = std::env::temp_dir().join(format!("koksha-secret-{}.txt", std::process::id()));
    std::fs::write(&path, "scheme").expect("write");
    anna.secret_send(&chat, "", None, Some(&path))
        .await
        .expect("send file");
    std::fs::remove_file(&path).ok();
    let with_file = eventually("file at Boris", || async {
        boris
            .secret_messages(&chat)
            .into_iter()
            .find(|m| m.file.is_some())
    })
    .await;
    let data = boris.secret_file(&chat, &with_file.id).await.expect("file");
    assert_eq!(data, "scheme".as_bytes());
    assert_eq!(anna.server_files().await.expect("files").files.len(), 1);

    anna.secret_close(&chat).await.expect("close");
    eventually("file erased from the server", || async {
        let f = anna.server_files().await.ok()?;
        f.files.is_empty().then_some(())
    })
    .await;
    eventually("closed at Boris", || async {
        (boris.secret_chats()[0].state == SecretState::Closed).then_some(())
    })
    .await;
    assert!(boris.secret_messages(&chat).is_empty());
    assert!(boris.secret_send(&chat, "more", None, None).await.is_err());
    boris.secret_dismiss(&chat);
    assert!(boris.secret_chats().is_empty());
    let _ = UpdateKind::Secret;
}

/// Anna shares a file directly, Boris downloads it, then Vera downloads from Boris when Anna no
/// longer shares.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn p2p_file_between_devices() {
    let base = server().await;
    let mut clients = Vec::new();
    for name in ["anna", "boris", "vera"] {
        let s = register(&base, name).await;
        let c = Client::in_memory(&s).expect("client");
        go_online(&c).await;
        clients.push((c, s.address));
    }
    let [(anna, _), (boris, boris_at), (vera, vera_at)] =
        clients.try_into().ok().expect("three of them");
    for (c, at) in [(&boris, &boris_at), (&vera, &vera_at)] {
        anna.request_contact(at, None, None).await.expect("request");
        let req = eventually("request", || async {
            c.contacts().await.ok()?.incoming.into_iter().next()
        })
        .await;
        c.accept_request(&req.id).await.expect("accept");
    }
    tokio::time::sleep(Duration::from_millis(500)).await;
    let room = anna
        .create_group("Files", vec![boris_at, vera_at])
        .await
        .expect("group");

    let dir = std::env::temp_dir().join(format!("koksha-p2p-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("dir");
    let src = dir.join("movie.bin");
    let data: Vec<u8> = (0..40_500_000u32).flat_map(|i| [(i % 253) as u8]).collect();
    std::fs::write(&src, &data).expect("write");
    anna.send_p2p_file(&room, &src, "look").await.expect("send");

    let find = |c: Client| {
        let room = room.clone();
        async move { find_item(&c, &room, |i| i.p2p.is_some()).await }
    };
    let got = eventually("file at Boris", || find(boris.clone())).await;
    let file = got.p2p.clone().expect("p2p");
    assert_eq!((file.name.as_str(), file.size), ("movie.bin", 40_500_000));
    assert_eq!(got.text, "look");
    assert_eq!(anna.p2p_transfer(&file.id).state, P2pState::Seeding);
    assert_eq!(boris.p2p_transfer(&file.id).state, P2pState::Absent);

    let ready = |c: Client| {
        let id = file.id.clone();
        async move {
            let t = c.p2p_transfer(&id);
            (t.state == P2pState::Seeding).then_some(t)
        }
    };
    boris
        .p2p_download(&room, &got.id, &dir.join("b"))
        .expect("download");
    let done = eventually("downloaded at Boris", || ready(boris.clone())).await;
    let path = done.path.expect("path");
    assert_eq!(std::fs::read(&path).expect("read"), data);
    // A file that is not small goes through several connections.
    let lines = done.note.rsplit(' ').nth(1).and_then(|n| n.parse().ok());
    assert!(lines > Some(1usize), "{}", done.note);

    // Editing the caption does not lose the file.
    let mine = eventually("file at Anna", || find(anna.clone())).await;
    anna.edit_message(&room, &mine.id, "new caption")
        .await
        .expect("edit");
    eventually("edit", || async {
        find(boris.clone())
            .await
            .filter(|i| i.text == "new caption")
    })
    .await;

    anna.p2p_set_seeding(&file.id, false).await.expect("stop");
    assert_eq!(anna.p2p_transfer(&file.id).state, P2pState::Ready);
    let got = eventually("file at Vera", || find(vera.clone())).await;
    vera.p2p_download(&room, &got.id, &dir.join("v"))
        .expect("download");
    let done = eventually("downloaded at Vera", || ready(vera.clone())).await;
    assert_eq!(std::fs::read(done.path.expect("path")).expect("read"), data);

    // Nothing to forward, deletion stops sharing.
    let other = anna.saved_room().await.expect("saved");
    assert_eq!(
        anna.forward_messages(&other, vec![mine.id.clone()], false)
            .expect("forward"),
        0
    );
    anna.delete_message(&room, &mine.id).await.expect("delete");
    eventually("sharing stopped", || async {
        (boris.p2p_transfer(&file.id).state == P2pState::Ready).then_some(())
    })
    .await;
    std::fs::remove_dir_all(&dir).ok();
}

/// Avatars of people and groups: known people learn on their own, the picture is downloaded with a
/// check.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn avatars_and_pins() {
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");

    let png = [b"\x89PNG\r\n\x1a\n".as_slice(), &[7; 64]].concat();
    assert!(
        account::set_avatar(&anna_s, Some(b"<svg>".to_vec()))
            .await
            .is_err()
    );
    account::set_avatar(&anna_s, Some(png.clone()))
        .await
        .expect("avatar");
    let uri = eventually("Anna's avatar at Boris", || async {
        boris.avatar_of(&anna_s.address)
    })
    .await;
    let dest = std::env::temp_dir().join(format!("koksha-avatar-{}", std::process::id()));
    boris.download_avatar(&uri, &dest).await.expect("download");
    assert_eq!(std::fs::read(&dest).expect("read"), png);
    std::fs::remove_file(&dest).ok();

    let group = anna
        .create_group("Friends", vec![boris_s.address.clone()])
        .await
        .expect("group");
    anna.set_room_avatar(&group, Some(png)).await.expect("set");
    let group_avatar = |c: Client| {
        let id = group.clone();
        async move { c.room(&id).ok()??.avatar }
    };
    eventually("group picture", || group_avatar(boris.clone())).await;

    let text = anna.saved_room().await.expect("saved");
    assert!(anna.pins(&text).await.expect("pins").is_empty());
    anna.send_message(
        &group,
        "we meet at seven",
        None,
        None,
        vec![],
        koksha_core::client::SendOptions::default(),
    )
    .expect("send");
    let msg = eventually("message", || {
        find_item(&boris, &group, |i| {
            i.text == "we meet at seven" && i.state == SendState::Sent
        })
    })
    .await;
    boris.pin_message(&group, &msg.id, true).await.expect("pin");
    let pins = eventually("pinned at Anna", || async {
        let p = anna.pins(&group).await.ok()?;
        (!p.is_empty()).then_some(p)
    })
    .await;
    assert_eq!(pins[0].text, "we meet at seven");
    boris
        .pin_message(&group, &msg.id, false)
        .await
        .expect("unpin");
    assert!(boris.pins(&group).await.expect("pins").is_empty());
}

/// A phone changed its network: the old connection says nothing, neither data nor its end.
#[tokio::test]
async fn a_dead_connection_is_noticed() {
    use std::sync::Arc;
    use std::sync::atomic::{AtomicUsize, Ordering};
    let base = server().await;
    let target = base.trim_start_matches("http://").to_owned();
    let proxy = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("proxy");
    let through = format!("http://{}", proxy.local_addr().expect("address"));
    // Connections with a smaller number are frozen: they stay open and pass nothing.
    let (alive_from, _) = tokio::sync::watch::channel(0usize);
    let alive_from = Arc::new(alive_from);
    let count = Arc::new(AtomicUsize::new(0));
    tokio::spawn({
        let (alive_from, count) = (alive_from.clone(), count.clone());
        async move {
            while let Ok((mut a, _)) = proxy.accept().await {
                let n = count.fetch_add(1, Ordering::SeqCst);
                let target = target.clone();
                let mut alive = alive_from.subscribe();
                tokio::spawn(async move {
                    let mut b = tokio::net::TcpStream::connect(target)
                        .await
                        .expect("server");
                    tokio::select! {
                        _ = tokio::io::copy_bidirectional(&mut a, &mut b) => {}
                        () = async { drop(alive.wait_for(|from| n < *from).await) } => std::future::pending().await,
                    }
                });
            }
        }
    });

    let mut anna_s = register(&base, "anna").await;
    anna_s.api_url = through;
    let anna = Client::in_memory(&anna_s).expect("anna");
    go_online(&anna).await;
    assert!(count.load(Ordering::SeqCst) > 0, "not through the proxy");

    let mut updates = anna.subscribe();
    alive_from.send_replace(count.load(Ordering::SeqCst));
    anna.check_connection();
    let mut seen = Vec::new();
    tokio::time::timeout(Duration::from_secs(25), async {
        while seen.last() != Some(&LinkState::Online) {
            seen.extend(updates.recv().await.expect("update").connection);
        }
    })
    .await
    .expect("connected again");
    assert!(seen.len() > 1, "the old connection was dropped: {seen:?}");
}

/// The server cannot give one chat: the others work, and the person is online.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn one_broken_chat_does_not_keep_offline() {
    use axum::response::IntoResponse;
    use std::sync::Arc;
    use std::sync::atomic::{AtomicBool, Ordering};
    let broken = Arc::new(AtomicBool::new(false));
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("bind");
    let base = format!("http://{}", listener.local_addr().expect("address"));
    let mut config = Config::for_tests(std::env::temp_dir());
    config.public_url = base.clone();
    let state = AppState::new(config, Storage::in_memory().expect("storage")).expect("state");
    let app = api::router(state).layer(axum::middleware::from_fn({
        let broken = broken.clone();
        move |request: axum::extract::Request, next: axum::middleware::Next| {
            let fails = broken.load(Ordering::SeqCst) && request.uri().path().ends_with("/events");
            async move {
                if fails {
                    return axum::http::StatusCode::INTERNAL_SERVER_ERROR.into_response();
                }
                next.run(request).await
            }
        }
    }));
    tokio::spawn(async move { axum::serve(listener, app).await });

    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let dir = std::env::temp_dir().join(format!("koksha-broken-chat-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let boris = Client::open(&boris_s, &dir).expect("boris");
    let anna = Client::in_memory(&anna_s).expect("anna");
    go_online(&anna).await;
    go_online(&boris).await;
    befriend(&anna, &boris).await;
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");
    write(&anna, &dm, "before", None);
    sees(&boris, &dm, "before").await;
    boris.stop();
    drop(boris);

    write(&anna, &dm, "after", None);
    sees(&anna, &dm, "after").await;
    eventually("sent", || async {
        let page = anna.timeline(&dm, None).await.ok()?;
        page.items
            .iter()
            .all(|i| i.state == SendState::Sent)
            .then_some(())
    })
    .await;
    broken.store(true, Ordering::SeqCst);
    let boris = Client::open(&boris_s, &dir).expect("boris again");
    go_online(&boris).await;
    assert_eq!(boris.link(), LinkState::Online);
    // What the page of the chat could not give comes with the stream.
    sees(&boris, &dm, "after").await;
    boris.stop();
    let _ = std::fs::remove_dir_all(dir);
}

/// A phone comes back after a break: only what is still unread is told about, once per chat.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn missed_messages_are_told_once() {
    let base = server().await;
    let target = base.trim_start_matches("http://").to_owned();
    let proxy = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .expect("proxy");
    let through = format!("http://{}", proxy.local_addr().expect("address"));
    let (network, _) = tokio::sync::watch::channel(true);
    let phone_network = network.clone();
    tokio::spawn(async move {
        while let Ok((mut a, _)) = proxy.accept().await {
            let mut on = network.subscribe();
            let target = target.clone();
            tokio::spawn(async move {
                if !*on.borrow() {
                    return;
                }
                let mut b = tokio::net::TcpStream::connect(target)
                    .await
                    .expect("server");
                tokio::select! {
                    _ = tokio::io::copy_bidirectional(&mut a, &mut b) => {}
                    () = async { drop(on.wait_for(|on| !on).await) } => {}
                }
            });
        }
    });

    let anna_s = register(&base, "anna").await;
    let mut phone_s = register(&base, "boris").await;
    let pc_s = account::login(LoginInput {
        login: "boris".into(),
        password: PASSWORD.into(),
        server: Some(base.clone()),
        device_name: "PC".into(),
    })
    .await
    .expect("login");
    phone_s.api_url = through;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let phone = Client::in_memory(&phone_s).expect("phone");
    let pc = Client::in_memory(&pc_s).expect("pc");
    for c in [&anna, &phone, &pc] {
        go_online(c).await;
    }
    anna.request_contact(&pc_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        pc.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    pc.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&pc_s.address).await.expect("dm");
    let group = anna
        .create_group("Friends", vec![pc_s.address.clone()])
        .await
        .expect("group");
    eventually("both chats on the phone", || async {
        (phone.rooms().ok()?.len() >= 2).then_some(())
    })
    .await;

    let mut updates = phone.subscribe();
    phone_network.send_replace(false);
    let send = |room: &str, text: &str| {
        anna.send_message(room, text, None, None, vec![], Default::default())
            .expect("send");
    };
    send(&dm, "read on the PC");
    send(&group, "one");
    send(&group, "two");
    let read = eventually("on the PC", || {
        find_item(&pc, &dm, |i| i.text == "read on the PC")
    })
    .await;
    pc.mark_read(&dm, &read.id).await.expect("read");
    eventually("the group on the PC", || {
        find_item(&pc, &group, |i| i.text == "two")
    })
    .await;

    phone_network.send_replace(true);
    phone.check_connection();
    let mut told = Vec::new();
    tokio::time::timeout(Duration::from_secs(20), async {
        loop {
            let u = updates.recv().await.expect("update");
            if matches!(u.kind, UpdateKind::Message | UpdateKind::Missed) {
                told.push((u.kind, u.room_id, u.body));
            }
            if u.connection == Some(LinkState::Online) {
                return;
            }
        }
    })
    .await
    .expect("connected again");
    let two = (UpdateKind::Missed, Some(group.clone()), Some("two".into()));
    assert_eq!(told, [two]);

    // Live again: every message is told about.
    send(&group, "three");
    eventually("the next message", || {
        let mut found = None;
        while let Ok(u) = updates.try_recv() {
            if u.kind == UpdateKind::Message {
                found = u.body;
            }
        }
        async move { (found? == "three").then_some(()) }
    })
    .await;
}

/// Search in one chat: words, author, time; a device without the old history loads it on the way.
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn search_in_a_chat() {
    use koksha_core::client::{MessageQuery, SendOptions};
    let base = server().await;
    let anna_s = register(&base, "anna").await;
    let boris_s = register(&base, "boris").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    let boris = Client::in_memory(&boris_s).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    anna.request_contact(&boris_s.address, None, None)
        .await
        .expect("request");
    let req = eventually("incoming request", || async {
        boris.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    boris.accept_request(&req.id).await.expect("accept");
    let dm = anna.open_dm(&boris_s.address).await.expect("dm");

    let say = |c: &Client, text: &str, ttl: Option<u32>| {
        let options = SendOptions {
            ttl,
            ..SendOptions::default()
        };
        c.send_message(&dm, text, None, None, vec![], options)
            .expect("send");
    };
    say(&anna, "Поставили ЁЛКУ на площади", None);
    eventually("the first at Boris", || {
        find_item(&boris, &dm, |i| i.text.contains("ЁЛКУ"))
    })
    .await;
    say(&boris, "елку **видел**, красивая", None);
    eventually("the answer at Anna", || {
        find_item(&anna, &dm, |i| i.text.contains("красивая"))
    })
    .await;
    say(&boris, "елку сожгу через минуту", Some(60));
    // More than one page of history.
    for n in 0..60 {
        say(&anna, &format!("message {n}"), None);
    }
    eventually("the last at Boris", || {
        find_item(&boris, &dm, |i| i.text == "message 59")
    })
    .await;

    let query = |text: &str| MessageQuery {
        text: text.to_owned(),
        ..MessageQuery::default()
    };
    let texts = |page: &koksha_core::client::MessageSearchPage| {
        page.items
            .iter()
            .map(|i| i.text.clone())
            .collect::<Vec<_>>()
    };
    let found = anna
        .search_messages(&dm, &query("елку"), None)
        .await
        .expect("search");
    assert_eq!(
        texts(&found),
        ["елку **видел**, красивая", "Поставили ЁЛКУ на площади"]
    );
    assert_eq!(
        found.next_before, None,
        "the whole history is looked through"
    );

    let of_boris = MessageQuery {
        sender: Some(boris_s.address.clone()),
        ..query("елку")
    };
    let found = anna
        .search_messages(&dm, &of_boris, None)
        .await
        .expect("by author");
    assert_eq!(texts(&found), ["елку **видел**, красивая"]);
    let answered = found.items[0].ts;

    let earlier = MessageQuery {
        until: Some(answered),
        ..query("")
    };
    let found = anna
        .search_messages(&dm, &earlier, None)
        .await
        .expect("by time");
    assert_eq!(texts(&found), ["Поставили ЁЛКУ на площади"]);

    // Many: page by page, without repeats.
    let first = anna
        .search_messages(&dm, &query("MESSAGE"), None)
        .await
        .expect("page");
    assert_eq!(first.items.len(), 30);
    let second = anna
        .search_messages(&dm, &query("message"), first.next_before)
        .await
        .expect("page");
    let mut all = texts(&first);
    all.extend(texts(&second));
    assert_eq!(
        all,
        (0..60)
            .rev()
            .map(|n| format!("message {n}"))
            .collect::<Vec<_>>()
    );

    // In all chats at once: what is on this device, with the chat of every message.
    let group = anna
        .create_group("Friends", vec![boris_s.address.clone()])
        .await
        .expect("group");
    anna.send_message(&group, "Ёлка у нас", None, None, vec![], Default::default())
        .expect("send");
    eventually("the group message is sent", || {
        find_item(&anna, &group, |i| {
            i.text.contains("Ёлка") && i.state == SendState::Sent
        })
    })
    .await;
    let found = anna
        .search_everywhere(&query("елк"), None)
        .expect("everywhere");
    let found: Vec<_> = found
        .items
        .iter()
        .map(|f| (f.room_id.as_str(), f.item.text.as_str()))
        .collect();
    assert_eq!(
        found,
        [
            (group.as_str(), "Ёлка у нас"),
            (dm.as_str(), "елку **видел**, красивая"),
            (dm.as_str(), "Поставили ЁЛКУ на площади")
        ]
    );
    for (rooms, expected) in [(vec![group.clone()], 1), (vec![dm.clone()], 2), (vec![], 0)] {
        let only = MessageQuery {
            rooms: Some(rooms),
            ..query("елк")
        };
        let page = anna.search_everywhere(&only, None).expect("in some");
        assert_eq!(page.items.len(), expected);
    }
    let mut next = None;
    let mut count = 0;
    loop {
        let page = anna
            .search_everywhere(&query("message"), next)
            .expect("everywhere");
        count += page.items.len();
        next = page.next_before;
        if next.is_none() {
            break;
        }
    }
    assert_eq!(count, 60);
}

fn write(c: &Client, room: &str, text: &str, reply_to: Option<String>) {
    c.send_message(room, text, reply_to, None, vec![], Default::default())
        .expect("send");
}

async fn sees(c: &Client, room: &str, text: &str) -> TimelineItem {
    // One's own message has its final id after sending.
    eventually(text, || {
        find_item(c, room, |i| i.text == text && i.state == SendState::Sent)
    })
    .await
}

async fn members_known(c: &Client, room: &str, n: usize) {
    eventually("members", || async {
        (c.members(room).await.ok()?.len() == n).then_some(())
    })
    .await;
}

/// What was written before a newcomer is read by them only if the inviter allowed it.
#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn earlier_messages_by_the_choice_of_the_inviter() {
    let base = server().await;
    let mut people = Vec::new();
    for name in ["anna", "boris", "clara", "denis"] {
        let session = register(&base, name).await;
        let client = Client::in_memory(&session).expect("client");
        go_online(&client).await;
        people.push(client);
    }
    let [anna, boris, clara, denis] = &people[..] else {
        unreachable!()
    };
    let space = anna.create_space("Friends").await.expect("space");
    let general = anna.spaces().expect("spaces")[0].channels[0]
        .room_id
        .clone();
    let open = anna.space_invite(&space, false, true).await.expect("link");
    let closed = anna.space_invite(&space, false, false).await.expect("link");
    let join = |c: &Client, link: &str| {
        let code = account::parse_invite(link)
            .and_then(|l| l.space)
            .expect("code");
        let c = c.clone();
        async move {
            c.join_space(&code.space, &code.code, code.history.as_deref())
                .await
                .expect("join")
        }
    };
    write(anna, &general, "from anna", None);
    let first = sees(anna, &general, "from anna").await;
    join(boris, &open.link).await;
    // The answer comes from another member too.
    sees(boris, &general, "from anna").await;
    write(boris, &general, "from boris", Some(first.id.clone()));
    sees(anna, &general, "from boris").await;

    join(clara, &open.link).await;
    sees(clara, &general, "from anna").await;
    let reply = sees(clara, &general, "from boris").await;
    let quote = reply.reply.expect("reply");
    assert_eq!(quote.text.as_deref(), Some("from anna"));
    let page = clara.timeline(&general, None).await.expect("timeline");
    assert!(!page.closed && !page.has_more);

    // The link without the permission: earlier messages are neither shown nor promised.
    join(denis, &closed.link).await;
    members_known(denis, &general, 4).await;
    write(boris, &general, "after denis", Some(first.id.clone()));
    let reply = sees(denis, &general, "after denis").await;
    let quote = reply.reply.expect("reply");
    assert!(quote.earlier && !quote.deleted && quote.text.is_none());
    let page = denis.timeline(&general, None).await.expect("timeline");
    assert!(!page.closed && !page.has_more);
    let messages = page.items.iter().filter(|i| i.kind == ItemKind::Message);
    assert_eq!(messages.count(), 1);
    // The permission can be given later, with a new link.
    join(denis, &open.link).await;
    sees(denis, &general, "from anna").await;

    // Of a deleted message nothing is left in the replies to it.
    anna.delete_messages(&general, vec![first.id.clone()])
        .await
        .expect("delete");
    eventually("the reply says so", || {
        find_item(clara, &general, |i| {
            i.text == "from boris"
                && i.reply
                    .as_ref()
                    .is_some_and(|r| r.deleted && !r.earlier && r.text.is_none())
        })
    })
    .await;
}

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
async fn earlier_messages_of_a_group() {
    let base = server().await;
    let (anna_s, boris_s) = (
        register(&base, "anna").await,
        register(&base, "boris").await,
    );
    let clara_s = register(&base, "clara").await;
    let anna = Client::in_memory(&anna_s).expect("anna");
    go_online(&anna).await;
    let mut others = Vec::new();
    for s in [&boris_s, &clara_s] {
        let c = Client::in_memory(s).expect("client");
        go_online(&c).await;
        befriend(&anna, &c).await;
        others.push(c);
    }
    let (boris, clara) = (&others[0], &others[1]);
    let group = anna.create_group("Trip", vec![]).await.expect("group");
    write(&anna, &group, "before all", None);
    sees(&anna, &group, "before all").await;

    anna.add_member(&group, boris.me(), true)
        .await
        .expect("add");
    sees(boris, &group, "before all").await;

    anna.add_member(&group, clara.me(), false)
        .await
        .expect("add");
    members_known(clara, &group, 3).await;
    write(&anna, &group, "now", None);
    sees(clara, &group, "now").await;
    let page = clara.timeline(&group, None).await.expect("timeline");
    assert!(!page.closed && page.items.iter().all(|i| i.text != "before all"));
}

/// Mutual contacts: only they can be added to a group.
async fn befriend(a: &Client, b: &Client) {
    a.request_contact(b.me(), None, None)
        .await
        .expect("request");
    let request = eventually("request", || async {
        b.contacts().await.ok()?.incoming.into_iter().next()
    })
    .await;
    b.accept_request(&request.id).await.expect("accept");
}

#[tokio::test(flavor = "multi_thread")]
async fn history_outlives_a_new_password() {
    let base = server().await;
    let login = async |password: &str| {
        account::login(LoginInput {
            login: "anna".into(),
            password: password.into(),
            server: Some(base.clone()),
            device_name: "Second".into(),
        })
        .await
    };
    let anna_s = register(&base, "anna").await;
    let phrase = account::enable_recovery(&anna_s, PASSWORD)
        .await
        .expect("phrase");
    let second_s = login(PASSWORD).await.expect("second device");
    let anna = Client::in_memory(&anna_s).expect("anna");
    go_online(&anna).await;
    let notes = anna.saved_room().await.expect("saved");
    anna.send_message(&notes, "keep me", None, None, vec![], Default::default())
        .expect("send");
    eventually("the note is sent", || {
        find_item(&anna, &notes, |i| i.text == "keep me")
    })
    .await;
    anna.sync_key_backup().await.expect("backup");

    let list = account::devices(&anna_s).await.expect("devices");
    assert_eq!(list.len(), 2);
    assert!(list[0].current && !list[1].current);
    assert_eq!(list[1].name, "Second");

    let wrong = anna
        .change_password(&anna_s, "wrong", "another password")
        .await
        .expect_err("wrong password");
    assert_eq!(
        wrong.api_code,
        Some(koksha_core::error::ErrorCode::Forbidden)
    );
    let now = anna
        .change_password(&anna_s, PASSWORD, "another password")
        .await
        .expect("new password");
    assert_ne!(now.backup_key, anna_s.backup_key);
    assert!(
        account::devices(&second_s).await.is_err(),
        "the other device is out"
    );
    assert!(login(PASSWORD).await.is_err());
    anna.sync_key_backup().await.expect("backup");

    // The backup opens with the new password.
    let third_s = login("another password").await.expect("login");
    let third = Client::in_memory(&third_s).expect("third");
    go_online(&third).await;
    eventually("history under the new password", || {
        find_item(&third, &notes, |i| i.text == "keep me")
    })
    .await;
    third.stop();

    // Logging out on a device by hand.
    let list = account::devices(&now).await.expect("devices");
    account::end_devices(&now, &[list[1].id.clone()])
        .await
        .expect("end");
    assert_eq!(account::devices(&now).await.expect("devices").len(), 1);
    assert!(account::devices(&third_s).await.is_err());
    anna.stop();

    // Reset by the phrase: nobody can open the old backup, the app still connects.
    let back =
        account::recover_with_phrase("anna", Some(base.clone()), &phrase, "third one", "Test")
            .await
            .expect("recover");
    let fresh = Client::in_memory(&back).expect("fresh");
    go_online(&fresh).await;
    fresh.stop();
}

#[tokio::test(flavor = "multi_thread")]
async fn a_report_gets_to_the_named_person() {
    let report = |text: &str, kind| Report {
        kind,
        text: text.into(),
        version: "1.0".into(),
        system: "Linux".into(),
        minutes: Some(5),
    };
    let nobody = server().await;
    let s = register(&nobody, "anna").await;
    let lonely = Client::in_memory(&s).expect("anna");
    assert_eq!(lonely.reports_to().await.expect("me"), None);
    let idea = report("x", ReportKind::Idea);
    assert!(lonely.send_report(&idea, None).await.is_err());

    let (base, _) = server_with(|c| {
        c.reports_to = Some(koksha_proto::user::address("boris", &c.domain));
    })
    .await;
    let anna = Client::in_memory(&register(&base, "anna").await).expect("anna");
    let boris = Client::in_memory(&register(&base, "boris").await).expect("boris");
    go_online(&anna).await;
    go_online(&boris).await;
    assert_eq!(
        anna.reports_to().await.expect("me").as_deref(),
        Some(boris.me())
    );
    anna.send_report(&report("no sound", ReportKind::Bug), Some("line".into()))
        .await
        .expect("sent without a contact request");
    boris
        .send_report(&report("an own note", ReportKind::Idea), None)
        .await
        .expect("to saved messages");
    let list = eventually("reports", || async {
        boris.reports().ok().filter(|l| l.len() == 2)
    })
    .await;
    assert!(anna.reports().expect("none").is_empty());
    // Only in the list: the chat with the sender is not even shown, and nothing is unread.
    assert!(list.iter().all(|r| r.fresh));
    for room in boris.rooms().expect("rooms") {
        let page = boris.timeline(&room.room_id, None).await.expect("timeline");
        assert!(
            page.items.iter().all(|i| i.kind == ItemKind::Member),
            "{:?}",
            page.items
        );
        assert_eq!((room.unread, room.last.is_none()), (0, true));
        assert!(room.unused || room.kind == koksha_proto::room::RoomKind::Saved);
    }
    let sent = anna.rooms().expect("rooms");
    assert!(sent.iter().any(|r| r.last.is_some()), "the sender keeps it");
    let newest = list.iter().map(|r| r.ts).max().expect("newest");
    boris.reports_seen(newest).await.expect("seen");
    assert!(boris.reports().expect("reports").iter().all(|r| !r.fresh));
    let bug = list
        .iter()
        .find(|r| r.report.kind == ReportKind::Bug)
        .expect("bug");
    assert_eq!(bug.report, report("no sound", ReportKind::Bug));
    assert_eq!(bug.sender, anna.me());
    let journal = boris.report_journal(bug).await.expect("journal");
    assert_eq!(journal.as_deref(), Some("line"));

    boris
        .set_reports_state(std::slice::from_ref(&bug.id), ReportState::Solved)
        .await
        .expect("solved");
    let solved = |l: Vec<ReportItem>| l.iter().filter(|r| r.state == ReportState::Solved).count();
    assert_eq!(solved(boris.reports().expect("reports")), 1);

    let dir = std::env::temp_dir().join(format!("koksha-reports-{}", std::process::id()));
    let (one, all) = (dir.join("one.txt"), dir.join("all.zip"));
    boris
        .export_reports(vec![bug.clone()], &one)
        .await
        .expect("one");
    boris.export_reports(list.clone(), &all).await.expect("all");
    let text = std::fs::read_to_string(&one).expect("text");
    assert!(text.contains("no sound") && text.ends_with("line"));
    assert!(std::fs::read(&all).expect("zip").starts_with(b"PK"));
    let _ = std::fs::remove_dir_all(&dir);

    boris
        .dismiss_messages(vec![bug.id.clone()])
        .await
        .expect("deleted");
    assert_eq!(boris.reports().expect("reports").len(), 1);
}

#[tokio::test(flavor = "multi_thread")]
async fn a_mention_gets_through_a_muted_chat() {
    let base = server().await;
    let anna = Client::in_memory(&register(&base, "anna").await).expect("anna");
    let boris = Client::in_memory(&register(&base, "boris").await).expect("boris");
    for c in [&anna, &boris] {
        go_online(c).await;
    }
    befriend(&anna, &boris).await;
    let group = anna
        .create_group("Friends", vec![boris.me().to_owned()])
        .await
        .expect("group");
    for c in [&anna, &boris] {
        members_known(c, &group, 2).await;
    }
    boris.set_muted(&group, Some(0)).await.expect("muted");
    boris
        .set_mentions_quiet(&group, true, true)
        .await
        .expect("quiet");
    let mut news = boris.subscribe();

    let list = anna.mention_list(&group).await.expect("list");
    assert_eq!(
        list.groups,
        [MentionGroup::Online, MentionGroup::Everyone],
        "any member of a group calls everybody"
    );
    let [who] = &list.people[..] else {
        panic!("only the other member: {list:?}")
    };
    assert_eq!(who.address, boris.me());
    let say = |text: String| {
        anna.send_message(&group, &text, None, None, vec![], SendOptions::default())
            .expect("sent")
    };
    say("nobody in particular".into());
    say("@everyone come".into());
    let named = format!("**{}** come", who.text);
    say(named.clone());

    let told = tokio::time::timeout(Duration::from_secs(20), async {
        loop {
            let u = news.recv().await.expect("update");
            if u.kind == UpdateKind::Message {
                return u;
            }
        }
    })
    .await
    .expect("told");
    assert_eq!((told.mention, told.muted), (Some(MentionKind::Me), true));
    assert_eq!(told.body, Some(format!("{} come", who.text)));
    let item = sees(&boris, &group, &named).await;
    assert!(item.mentions_me);
    let mention = item.spans[0].mention.as_ref().expect("cut out");
    assert_eq!(
        (mention.user.as_deref(), mention.me),
        (Some(boris.me()), true)
    );
    assert!(sees(&boris, &group, "@everyone come").await.mentions_me);
    assert!(
        !sees(&boris, &group, "nobody in particular")
            .await
            .mentions_me
    );
    assert!(!sees(&anna, &group, &named).await.mentions_me);

    let room = || boris.room(&group).expect("room").expect("known");
    assert!(room().mentioned && room().group_mentions_quiet && !room().mentions_quiet);
    boris.mark_read(&group, &item.id).await.expect("read");
    for _ in 0..100 {
        if !room().mentioned {
            return;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    panic!("still mentioned after reading");
}
