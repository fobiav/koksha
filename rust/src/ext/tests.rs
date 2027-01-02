use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use super::super::worker::PATIENCE;
use super::*;

/// Chats of a test: writes down what extensions do.
struct TestChats {
    did: Mutex<Sender<String>>,
    kept: Mutex<HashMap<String, Vec<u8>>>,
}

impl Chats for TestChats {
    fn kind(&self, _: &str) -> &'static str {
        "group"
    }
    fn title(&self, room: &str) -> String {
        room.to_owned()
    }
    fn react(&self, room: &str, message: &str, emoji: &str) -> Result<(), String> {
        let did = format!("react {room} {message} {emoji}");
        self.did
            .lock()
            .expect("lock")
            .send(did)
            .map_err(|e| e.to_string())
    }
    fn send(&self, room: &str, text: &str, _: Option<String>, ext: &str) -> Result<(), String> {
        let did = format!("send {room} {text} ({ext})");
        self.did
            .lock()
            .expect("lock")
            .send(did)
            .map_err(|e| e.to_string())
    }
    fn load(&self, ext: &str, room: &str) -> Option<Vec<u8>> {
        self.kept
            .lock()
            .expect("lock")
            .get(&format!("{ext} {room}"))
            .cloned()
    }
    fn save(&self, ext: &str, room: &str, bytes: &[u8]) -> Result<(), String> {
        let key = format!("{ext} {room}");
        self.kept.lock().expect("lock").insert(key, bytes.to_vec());
        Ok(())
    }
    fn forget(&self, ext: &str) {
        self.kept
            .lock()
            .expect("lock")
            .retain(|k, _| !k.starts_with(ext));
    }
}

struct Bench {
    dir: PathBuf,
    ext: Extensions,
    updates: broadcast::Receiver<Update>,
    did: Receiver<String>,
}

impl Drop for Bench {
    fn drop(&mut self) {
        std::fs::remove_dir_all(&self.dir).ok();
    }
}

fn bench() -> Bench {
    bench_with(&[])
}

fn bench_with(official: &[&str]) -> Bench {
    let dir =
        std::env::temp_dir().join(format!("koksha-ext-{}", hash(&crate::crypto::random_id())));
    let ext = Extensions::with_official(&dir, "ru", official);
    let (did, heard) = channel();
    ext.set_chats_of_account(Some(Arc::new(TestChats {
        did: Mutex::new(did),
        kept: Mutex::default(),
    })));
    Bench {
        dir,
        updates: ext.subscribe(),
        ext,
        did: heard,
    }
}

fn file(header: &Value, code: &str) -> String {
    let mut all = json!({
        "api": 1, "id": "probe", "name": "Probe", "version": "1.0.0", "description": "A test",
    });
    for (k, v) in header.as_object().expect("an object") {
        all[k] = v.clone();
    }
    format!("/* koksha-extension\n{all}\n*/\n{code}")
}

impl Bench {
    /// Installs and agrees to everything.
    fn put(&self, header: &Value, code: &str) -> String {
        let id = self
            .ext
            .install(&file(header, code), None)
            .expect("installs");
        let consent = self.item(&id).manifest.consent();
        self.ext.allow(&id, &consent).expect("allows");
        id
    }

    fn item(&self, id: &str) -> Item {
        let all = self.ext.list();
        all.into_iter().find(|i| i.id == id).expect("is there")
    }

    /// The next thing of a kind.
    fn next(&mut self, kind: &str) -> Value {
        let until = Instant::now() + PATIENCE;
        while Instant::now() < until {
            match self.updates.try_recv() {
                Ok(u) if u.kind == kind => return serde_json::from_str(&u.json).expect("json"),
                Ok(_) => {}
                Err(_) => std::thread::sleep(Duration::from_millis(5)),
            }
        }
        panic!("no {kind}, the journal: {:?}", self.journals());
    }

    fn journals(&self) -> Vec<Entry> {
        let all = self.ext.list();
        all.iter().flat_map(|i| self.ext.journal(&i.id)).collect()
    }

    /// Waits for a line in the journal.
    fn wrote(&self, id: &str, text: &str) {
        let until = Instant::now() + PATIENCE;
        while Instant::now() < until {
            if self.ext.journal(id).iter().any(|e| e.text.contains(text)) {
                return;
            }
            std::thread::sleep(Duration::from_millis(5));
        }
        panic!("no {text:?} in {:?}", self.ext.journal(id));
    }

    fn message(&self, room: &str, id: &str, text: &str) {
        self.ext.message(&Fresh {
            id: id.into(),
            room_id: room.into(),
            sender: "anna@example.org".into(),
            sender_name: "Anna".into(),
            text: text.into(),
            ts: 1,
            ..Fresh::default()
        });
    }

    fn did(&self) -> String {
        self.did
            .recv_timeout(PATIENCE)
            .unwrap_or_else(|_| panic!("nothing was done, the journal: {:?}", self.journals()))
    }

    fn did_nothing(&self) {
        assert_eq!(self.did.recv_timeout(Duration::from_millis(300)).ok(), None);
    }
}

const CLOWN: &str = "koksha.chat((chat) => chat.on('message', (m) => {
    if (!m.mine) chat.react(m, chat.settings.emoji);
}));";

fn clown() -> Value {
    json!({
        "permissions": ["chat.read", "chat.react"],
        "settings": [{ "key": "emoji", "type": "emoji", "title": "Reaction", "default": "🤡" }],
    })
}

#[test]
fn works_only_after_the_person_agrees_and_only_in_chosen_chats() {
    let b = bench();
    let id = b
        .ext
        .install(&file(&clown(), CLOWN), None)
        .expect("installs");
    assert!(!b.item(&id).enabled && !b.item(&id).running);
    assert!(b.ext.enable(&id, true).is_err(), "nothing is allowed yet");
    let consent = b.item(&id).manifest.consent();
    assert!(
        b.ext.allow(&id, "[[],[]]").is_err(),
        "something else was shown"
    );
    b.ext.allow(&id, &consent).expect("allows");
    b.message("r1", "m1", "hi");
    b.did_nothing();
    b.ext
        .set_chats(&id, false, vec!["r1".into()])
        .expect("chats");
    b.message("r2", "m2", "hi");
    b.message("r1", "m3", "hi");
    assert_eq!(b.did(), "react r1 m3 🤡");
    b.ext.set_value(&id, "emoji", json!("🎄")).expect("fits");
    b.ext.set_chats(&id, true, vec![]).expect("all");
    b.message("r2", "m4", "hi");
    assert_eq!(b.did(), "react r2 m4 🎄");
    b.ext.enable(&id, false).expect("turns off");
    b.message("r2", "m5", "hi");
    b.did_nothing();
}

#[test]
fn a_new_version_that_wants_more_waits_for_consent() {
    let b = bench();
    let id = b.put(&clown(), CLOWN);
    let mut more = clown();
    more["version"] = json!("1.0.1");
    b.ext.install(&file(&more, CLOWN), None).expect("updates");
    assert!(b.item(&id).running, "it needs the same");
    more["permissions"] = json!(["chat.read", "chat.react", "chat.send"]);
    b.ext.install(&file(&more, CLOWN), None).expect("updates");
    assert!(!b.item(&id).running && !b.item(&id).allowed);
    let mut site = clown();
    site["hosts"] = json!(["api.example.com"]);
    b.ext.install(&file(&site, CLOWN), None).expect("updates");
    assert!(!b.item(&id).running, "a new site is asked about too");
}

#[test]
fn nothing_can_be_allowed_or_installed_from_inside() {
    let mut b = bench();
    b.put(
        &json!({ "permissions": ["look", "voice", "control", "chat.read", "chat.react", "chat.send"] }),
        "koksha.app((app) => {
            const found = [];
            const walk = (o, path, seen = new Set()) => {
                if (!o || (typeof o !== 'object' && typeof o !== 'function') || seen.has(o)) return;
                seen.add(o);
                for (const k of Object.getOwnPropertyNames(o)) {
                    let v; try { v = o[k]; } catch { continue; }
                    found.push(k);
                    walk(v, path + '.' + k, seen);
                }
            };
            walk(app); walk(globalThis.koksha); walk(globalThis.ui);
            const bad = /allow|install|enable|permission|grant|consent|extension/i;
            app.window('found', ui.text(JSON.stringify([
                found.filter((k) => bad.test(k)),
                typeof globalThis.__ask, typeof globalThis.__start,
            ])));
        });",
    );
    let found = b.next("window")["content"]["text"].to_string();
    assert_eq!(found, r#""[[],\"undefined\",\"undefined\"]""#);
}

#[test]
fn requests_without_permission_are_refused() {
    let b = bench();
    let code = "koksha.app((app) => {
        const no = (name, f) => { try { f(); app.log(name + ' passed'); }
            catch (e) { app.log(name + ' refused'); } };
        no('look', () => app.look({}));
        no('effect', () => app.effect({}));
        no('feel', () => app.feel({}));
        no('voice', () => app.voice({}));
        no('control', () => app.control({}));
        app.on('control', () => app.log('control passed'));
        app.fetch('https://example.com/').then(() => app.log('fetch passed'),
            () => app.log('fetch refused'));
    });
    koksha.chat((chat) => chat.on('command', () => {
        for (const f of [() => chat.react('m', '🤡'), () => chat.send('spam')]) {
            try { f(); chat.log('chat passed'); } catch (e) { chat.log('chat refused'); }
        }
        chat.log('end');
    }));";
    let id = b.put(
        &json!({ "commands": [{ "name": "try", "about": "x" }] }),
        code,
    );
    b.ext.event(&id, "control", json!({ "role": null }));
    b.ext.command(&id, "r1", "try", "");
    b.wrote(&id, "end");
    b.wrote(&id, "fetch refused");
    let journal = b.ext.journal(&id);
    assert!(
        !journal.iter().any(|e| e.text.contains("passed")),
        "{journal:?}"
    );
    b.did_nothing();
}

#[test]
fn copies_of_chats_do_not_know_each_other() {
    let b = bench();
    let code = "let all = [];
        koksha.chat((chat) => chat.on('message', (m) => {
            all.push(m.text);
            globalThis.shared = (globalThis.shared ?? '') + m.text;
            chat.storage.set('kept', [...(chat.storage.get('kept') ?? []), m.text]);
            chat.send(JSON.stringify([all, globalThis.shared, chat.storage.get('kept')]));
        }));";
    let id = b.put(&json!({ "permissions": ["chat.read", "chat.send"] }), code);
    b.ext.set_chats(&id, true, vec![]).expect("all");
    b.message("r1", "m1", "secret");
    assert_eq!(
        b.did(),
        r#"send r1 [["secret"],"secret",["secret"]] (Probe)"#
    );
    b.message("r2", "m2", "x");
    assert_eq!(b.did(), r#"send r2 [["x"],"x",["x"]] (Probe)"#);
}

#[test]
fn reading_chats_with_internet_is_not_for_all_chats() {
    let b = bench();
    let header = json!({ "permissions": ["chat.read"], "hosts": ["api.example.com"] });
    let id = b.put(&header, "");
    assert!(b.ext.set_chats(&id, true, vec![]).is_err());
    assert!(b.ext.set_chats(&id, false, vec!["r1".into()]).is_ok());
}

#[test]
fn people_have_no_addresses() {
    let b = bench();
    let code = "koksha.chat((chat) => chat.on('message', (m) =>
        chat.send(JSON.stringify([m, chat.settings.who === m.author.id]))));";
    let header = json!({
        "permissions": ["chat.read", "chat.send"],
        "settings": [{ "key": "who", "type": "person", "title": "Who" }],
    });
    let id = b.put(&header, code);
    b.ext.set_chats(&id, true, vec![]).expect("all");
    let who = json!("anna@example.org");
    b.ext.set_value(&id, "who", who).expect("fits");
    b.message("r1", "m1", "hi");
    let did = b.did();
    assert!(
        !did.contains("example.org") && did.contains("true]"),
        "{did}"
    );
}

#[test]
fn a_flood_is_stopped() {
    let b = bench();
    let code = "koksha.chat((chat) => chat.on('message', () => {
        for (let i = 0; i < 100; i++) chat.send('spam ' + i);
    }));";
    let id = b.put(&json!({ "permissions": ["chat.read", "chat.send"] }), code);
    b.ext.set_chats(&id, true, vec![]).expect("all");
    b.message("r1", "m1", "hi");
    b.wrote(&id, "too many");
    assert_eq!(b.did.try_iter().count(), 10);
}

#[test]
fn a_hanging_extension_is_turned_off_and_the_rest_works() {
    let b = bench();
    let id = b.put(
        &json!({}),
        "koksha.app((app) => setInterval(() => { for (;;) {} }, 50));",
    );
    let mut good = clown();
    good["id"] = json!("good");
    let good = b.put(&good, CLOWN);
    let until = Instant::now() + PATIENCE;
    while b.item(&id).enabled && Instant::now() < until {
        std::thread::sleep(Duration::from_millis(10));
    }
    let item = b.item(&id);
    assert!(!item.enabled && !item.running);
    assert!(item.problem.is_some_and(|p| p.contains("too long")));
    assert!(b.item(&good).running);
}

#[test]
fn windows_timers_and_presses() {
    let mut b = bench();
    let id = b.put(
        &json!({}),
        "koksha.app((app) => {
            let n = 0;
            const show = () => app.window('Counter', ui.column(ui.text(n),
                ui.button('More', () => { n += 1; show(); })));
            setTimeout(show, 60);
        });",
    );
    let w = b.next("window");
    assert_eq!(w["content"]["children"][0]["text"], "0");
    let call = w["content"]["children"][1]["onPress"]["call"].as_u64();
    b.ext.ui(&id, call.expect("a number"), json!([]));
    assert_eq!(b.next("window")["content"]["children"][0]["text"], "1");
}

/// An update of the app must not break the files people already have: with `"api": 1` every name here
/// is a promise. The lists only grow; a name that is not needed any more goes on working.
#[test]
fn nothing_of_the_first_interface_goes_away() {
    let mut b = bench();
    let everywhere = "settings language version storage toast log fetch";
    let app = "on look effect feel voice control panel mode window";
    let chat = "on kind react send note draft";
    let ui = "column row text divider button toggle slider choice input image pad canvas";
    let events = "button settings call control close";
    let code = format!(
        "const lost = (thing, names) => names.split(' ').filter((n) => !(n in thing));
        koksha.app((app) => {{
            '{events}'.split(' ').forEach((e) => app.on(e, () => {{}}));
            app.toast(JSON.stringify([...lost(app, '{everywhere} {app}'), ...lost(ui, '{ui}')]));
        }});
        koksha.chat((chat) => {{
            ['message', 'action', 'command', 'settings'].forEach((e) => chat.on(e, () => {{}}));
            const names = lost(chat, '{everywhere} {chat}');
            if (names.length) throw new Error(names.join(' '));
        }});"
    );
    b.put(&json!({}), &code);
    assert_eq!(b.next("toast"), "[]");
    assert!(b.journals().iter().all(|e| e.kind != "error"));
}

/// Written when an extension drew its switch itself, and left turned off by it.
#[test]
fn an_extension_with_its_own_switch_works_with_the_switch_of_the_app() {
    let mut b = bench();
    let id = b.put(
        &json!({ "permissions": ["look"] }),
        "koksha.app((app) => {
            let on = app.storage.get('on', false);
            const apply = () => {
                app.mode({ title: 'Old', icon: '❄️', color: '#545CB4', on, onChange: (v) => {
                    on = v; app.storage.set('on', on); apply();
                } });
                app.look(on ? { radius: 3 } : null);
            };
            apply();
        });",
    );
    assert_eq!(b.next("look")["radius"], 3);
    b.ext.pause(&id, true).expect("pauses");
    b.next("stopped");
    b.ext.pause(&id, false).expect("goes on");
    while b.next("look")["radius"] != 3 {}
    assert!(b.journals().iter().all(|e| e.kind != "error"));
}

#[test]
fn what_is_shown_before_anyone_listens_is_not_lost() {
    let b = bench();
    b.put(
        &json!({ "permissions": ["look"] }),
        "koksha.app((app) => app.look({ radius: 0 }));",
    );
    let again = Extensions::with_official(&b.dir, "ru", &[]);
    // The interface comes later than the extension has started.
    std::thread::sleep(Duration::from_millis(300));
    let mut late = Bench {
        dir: b.dir.clone(),
        updates: again.subscribe(),
        ext: again,
        did: channel().1,
    };
    assert_eq!(late.next("look")["radius"], 0);
}

#[test]
fn choices_live_through_a_restart_and_a_failed_start_holds_extensions() {
    let b = bench();
    let id = b.put(&clown(), CLOWN);
    b.ext.set_chats(&id, true, vec![]).expect("all");
    let again = Extensions::with_official(&b.dir, "ru", &[]);
    assert!(again.is_running() && again.list()[0].all_chats);
    // That start has not told that all is well.
    let held = Extensions::with_official(&b.dir, "ru", &[]);
    assert!(held.held() && !held.is_running());
    held.release().expect("releases");
    assert!(held.is_running());
    held.started();
    let fine = Extensions::with_official(&b.dir, "ru", &[]);
    assert!(!fine.held() && fine.is_running());
    // A file changed by someone else does not run.
    for f in std::fs::read_dir(b.dir.join("extensions")).expect("a folder") {
        let path = f.expect("a file").path();
        if path.extension().is_some_and(|e| e == "js") {
            std::fs::write(&path, file(&clown(), "koksha.app(() => {})")).expect("writes");
        }
    }
    fine.started();
    assert!(
        Extensions::with_official(&b.dir, "ru", &[])
            .list()
            .is_empty()
    );
}

#[test]
fn official_extensions_work() {
    let mut b = bench_with(OFFICIAL);
    let all = b.ext.list();
    assert_eq!(all.len(), OFFICIAL.len(), "every header is read");
    for i in &all {
        assert!(!i.enabled, "{} is off until it is turned on", i.id);
        let texts = serde_json::to_value(&i.manifest).expect("json");
        let languages = |text: &Value| text.as_object().map(|t| t.len());
        assert_eq!(languages(&texts["description"]), Some(10), "{}", i.id);
        // "RageMode" is a name of its own and the same everywhere.
        let name = &texts["name"];
        assert!(name.is_string() || languages(name) == Some(10), "{name}");
        b.ext.allow(&i.id, &i.manifest.consent()).expect("allows");
    }
    let look = b.next("look");
    assert_eq!(look["font"], "Montserrat");
    b.ext
        .set_value("official/looks", "look", json!("dawn"))
        .expect("fits");
    assert_eq!(b.next("look")["font"], "Nunito");

    let stereo = "official/stereo";
    b.ext.event(stereo, "button", json!("menu"));
    assert_eq!(b.next("window")["title"], "Стерео микрофон");
    b.ext.event(stereo, "call", json!({"active": true}));
    // Around the head: there is every side in one turn, never right by the ear.
    let places: Vec<Value> = std::iter::repeat_with(|| b.next("voice"))
        .filter(|v| !v.is_null())
        .take(75)
        .collect();
    let pans = || places.iter().filter_map(|v| v["pan"].as_f64());
    assert!(pans().fold(0.0, f64::max) > 0.9 && pans().fold(0.0, f64::min) < -0.9);
    assert!(places.iter().all(|v| v["distance"].as_f64() > Some(0.2)));
    b.ext.event(stereo, "call", json!({"active": false}));
    while !b.next("voice").is_null() {}
    b.ext.event(stereo, "close", Value::Null);

    let control = "official/control";
    b.ext.event(control, "button", json!("menu"));
    let titled = |w: &Value, title: &str| -> Value {
        let all = w["content"].as_array().expect("a list");
        let found = |n: &&Value| n["title"] == title;
        let row = all[0]["children"].as_array().expect("the pages");
        row.iter()
            .chain(all)
            .find(found)
            .cloned()
            .expect("is there")
    };
    let call = |n: &Value, name: &str| n[name]["call"].as_u64().expect("a call");
    let window = std::iter::repeat_with(|| b.next("window"))
        .find(|w| w["title"] == "Удалённое управление")
        .expect("its window");
    b.ext.ui(
        control,
        call(&titled(&window, "Как выглядит мой"), "onChange"),
        json!(["ring"]),
    );
    let ring = b.next("control");
    assert_eq!(
        (&ring["shape"], &ring["cursor"]),
        (&json!("ring"), &json!("theirs")),
        "only the one of the other computer unless it is changed"
    );
    let window = b.next("window");
    b.ext.ui(
        control,
        call(&titled(&window, "Картинка"), "onPress"),
        json!([]),
    );
    let window = b.next("window");
    b.ext.ui(
        control,
        call(&titled(&window, "Что важнее"), "onChange"),
        json!(["sharp"]),
    );
    let sharp = b.next("control");
    assert_eq!((&sharp["kbps"], &sharp["size"]), (&json!(20000), &json!(1)));
    let window = b.next("window");
    b.ext.ui(
        control,
        call(&titled(&window, "Держать задержку"), "onChange"),
        json!([40]),
    );
    b.next("control");
    let delay =
        |ms: f64| json!({ "role": "controlling", "stats": { "total": ms - 10.0, "control": ms } });
    let feed = |b: &Bench, ms: f64, seconds: usize| {
        for _ in 0..seconds {
            b.ext.event(control, "control", delay(ms));
        }
    };
    feed(&b, 90.0, 5);
    let eased = b.next("control");
    assert_eq!(
        (&eased["kbps"], &eased["keep"]),
        (&json!(8000), &json!("speed"))
    );
    // It helps, and there is room again.
    feed(&b, 20.0, 8 + 5 + 30);
    assert_eq!(b.next("control")["kbps"], 20000);
    // It does not help: the picture is not made worse in vain.
    feed(&b, 90.0, 8 + 4 * (8 + 5) + 5);
    let speeds: Vec<_> = (0..5).map(|_| b.next("control")["kbps"].clone()).collect();
    assert_eq!(speeds, [8000, 6000, 4000, 2000, 20000].map(|v| json!(v)));
    b.ext.event(control, "control", json!({ "role": null }));
    // The numbers open by themselves when there are some.
    let numbers = json!({ "role": "controlling", "stats": {
        "encoding": 4.0, "way": 9.5, "buffer": 12.0, "decoding": 2.0, "total": 27.5, "whole": true,
        "direct": true, "line": true, "input": 11.0, "doing": 0.4, "control": 38.9, "inputLost": 0.0,
        "width": 1440, "height": 810, "fps": 59.6, "codec": "H.264", "kbps": 7400, "loss": 0.1,
    }});
    for _ in 0..3 {
        b.ext.event(control, "control", numbers.clone());
    }
    b.ext.event(control, "button", json!("call"));
    let window = std::iter::repeat_with(|| b.next("window"))
        .find(|w| w["content"][2]["style"] == "title")
        .expect("the numbers");
    assert_eq!(
        window["content"][2]["text"],
        "От движения до картинки: ≈ 39 мс"
    );
    let line = &window["content"]
        .as_array()
        .and_then(|all| all.iter().find(|n| n["kind"] == "canvas"))
        .expect("a chart")["shapes"]
        .as_array()
        .expect("lines")
        .last()
        .expect("a line")["points"];
    assert_eq!(line[2][0], 320, "the last second is at the right edge");
    b.ext.event(control, "close", Value::Null);

    let rage = "official/ragemode";
    b.ext
        .set_value(rage, "style", json!("blast"))
        .expect("fits");
    let feel = std::iter::repeat_with(|| b.next("feel"))
        .find(|f| f["style"]["cubes"] == true)
        .expect("the blast");
    assert_eq!(feel["title"], "ЯРОСТЬ");
    assert_eq!(feel["rage"], 25);
    b.ext.set_value(rage, "rage", json!(false)).expect("fits");
    assert_eq!(b.next("feel")["rage"], 0);
    b.ext.set_value(rage, "rage", json!(true)).expect("fits");
    b.ext.pause(rage, true).expect("pauses");
    b.next("stopped");
    let found = |b: &Bench| {
        b.ext
            .list()
            .into_iter()
            .find(|i| i.id == rage)
            .expect("listed")
    };
    let i = found(&b);
    assert_eq!((i.enabled, i.paused, i.running), (true, true, false));
    b.ext.pause(rage, false).expect("goes on");
    assert!(found(&b).running);
    assert_eq!(b.next("feel")["rage"], 25);
    b.ext.show_switch(rage, false).expect("hides");
    assert!(found(&b).switch_hidden);

    b.ext
        .set_chats("official/reactions", true, vec![])
        .expect("all");
    b.message("r1", "m1", "hi");
    assert_eq!(b.did(), "react r1 m1 🤡");

    b.ext.event("official/weather", "button", json!("open"));
    assert_eq!(b.next("window")["title"], "Погода");
    b.ext
        .set_value("official/weather", "panel", json!("card"))
        .expect("fits");
    let panel = b.next("panel");
    assert_eq!(panel["text"], "Выбрать город для погоды");
    let press = panel["onPress"]["call"].as_u64().expect("a function");
    b.ext.ui("official/weather", press, json!([]));
    assert_eq!(b.next("window")["title"], "Погода");
    b.ext.command("official/weather", "r1", "weather", " ");
    assert!(b.next("toast").as_str().expect("text").contains("/weather"));

    let ru = Fresh {
        id: "m2".into(),
        room_id: "r1".into(),
        text: "Привет, как дела?".into(),
        ..Fresh::default()
    };
    b.ext.action("official/translator", "translate", ru);
    assert_eq!(b.next("note")["text"], "…");
    assert_eq!(b.next("note")["text"], "Это уже на нужном языке");

    let wrong: Vec<_> = b.journals();
    assert!(!wrong.iter().any(|e| e.kind == "error"), "{wrong:?}");
}

/// What `docs/EXTENSIONS.md` promises, by its own examples.
#[test]
fn the_examples_of_the_guide_work() {
    // Git on Windows may end lines its own way.
    let guide = include_str!("../../../docs/EXTENSIONS.md").replace("\r\n", "\n");
    let (whole, parts): (Vec<_>, Vec<_>) = guide
        .split("```js\n")
        .skip(1)
        .filter_map(|part| part.split("```").next())
        .partition(|part| part.starts_with("/* koksha-extension"));
    let mut b = bench();
    let id = b.ext.install(whole[0], None).expect("installs");
    b.ext
        .allow(&id, &b.item(&id).manifest.consent())
        .expect("allows");
    b.ext.command(&id, "r1", "dice", "20");
    let draft = b.next("draft");
    assert!(draft.as_str().expect("text").ends_with("of 20"), "{draft}");

    let header = json!({
        "permissions": ["look", "voice", "control"], "hosts": ["api.example.com"],
    });
    assert!(parts.len() > 8);
    for part in parts {
        let code = if part.contains("koksha.app(") {
            part.to_owned()
        } else {
            format!("koksha.app((app) => {{\n{part}\n}});")
        };
        b.put(
            &header,
            &format!("{code}\nkoksha.app((app) => app.toast('done'));"),
        );
        b.next("toast");
        let wrong = b.journals();
        assert!(
            !wrong.iter().any(|e| e.kind == "error"),
            "{part}\n{wrong:?}"
        );
    }
}
