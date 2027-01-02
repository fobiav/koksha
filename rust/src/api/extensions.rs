//! Extensions for the interface. Everything that gives rights is here and is called after a press.

use std::collections::HashMap;
use std::path::Path;
use std::sync::{Arc, Mutex, OnceLock};

use flutter_rust_bridge::frb;
use tokio::sync::broadcast::error::RecvError;
use tokio::task::JoinHandle;

use super::client::{KokshaClient, on_core};
use crate::client::catalogue::{Listed, Offer};
use crate::client::runtime;
use crate::error::{CoreError, CoreErrorKind};
use crate::ext::manifest::{Choice, FieldKind, Manifest, Permission, Place, Text};
use crate::ext::{Extensions, Item, Origin};
use crate::frb_generated::StreamSink;

type R<T> = Result<T, CoreError>;

pub enum ExtensionOrigin {
    /// Comes with the app.
    Official,
    /// From a file on this device.
    Own,
    /// From the catalogue of a server.
    Public,
}

pub enum ExtensionPermission {
    Look,
    Voice,
    Control,
    ChatAction,
    ChatRead,
    ChatReact,
    ChatSend,
    DrawingsLocal,
}

pub enum ExtensionFieldKind {
    Toggle,
    Text,
    Number,
    Choice,
    Emoji,
    Color,
    Person,
}

pub struct ExtensionOption {
    pub value: String,
    pub title: String,
}

pub struct ExtensionField {
    pub key: String,
    pub kind: ExtensionFieldKind,
    pub title: String,
    pub about: Option<String>,
    pub options: Vec<ExtensionOption>,
    pub min: Option<f64>,
    pub max: Option<f64>,
    pub step: Option<f64>,
    /// The current value as JSON.
    pub value: String,
}

/// An item in the menu of a message, a command or a button.
pub struct ExtensionEntry {
    pub id: String,
    pub icon: String,
    pub title: String,
}

pub struct ExtensionItem {
    pub id: String,
    pub origin: ExtensionOrigin,
    /// Address of the person who has published it.
    pub publisher: Option<String>,
    pub name: String,
    pub icon: String,
    pub version: String,
    pub description: String,
    pub permissions: Vec<ExtensionPermission>,
    pub hosts: Vec<String>,
    /// What `extension_allow` has to be given back.
    pub consent: String,
    pub enabled: bool,
    pub allowed: bool,
    pub running: bool,
    /// Turned on, but resting until its switch in the title bar is turned.
    pub paused: bool,
    pub toggle: ExtensionSwitch,
    /// The person wants the switch in the title bar.
    pub toggle_shown: bool,
    pub problem: Option<String>,
    /// A newer version in the catalogue.
    pub update: Option<String>,
    /// Taken away by a server administrator as harmful.
    pub withdrawn: bool,
    pub works_in_chats: bool,
    /// Reads chats and goes to the internet: chats are chosen one by one.
    pub leaks_chats: bool,
    pub all_chats: bool,
    pub chats: Vec<String>,
    pub fields: Vec<ExtensionField>,
    pub actions: Vec<ExtensionEntry>,
    pub commands: Vec<ExtensionEntry>,
    pub call_buttons: Vec<ExtensionEntry>,
    pub menu_buttons: Vec<ExtensionEntry>,
}

/// The switch of an extension in the title bar.
pub struct ExtensionSwitch {
    /// Emoji while it works and while it is paused.
    pub on: String,
    pub off: String,
    /// `#rrggbb`: the switch and the mark of the app while it works.
    pub color: Option<String>,
    /// The name of the app in capitals while it works.
    pub caps: bool,
    /// Instead of the emoji: the words for paused and working.
    pub words: Option<(String, String)>,
}

/// An extension in the catalogue of the server.
pub struct PublicExtension {
    /// The id it has when installed.
    pub id: String,
    pub owner: String,
    pub name: String,
    pub title: String,
    pub description: String,
    pub icon: String,
    pub version: String,
    pub at: i64,
    /// Those who may publish new versions besides the owner.
    pub helpers: Vec<String>,
}

/// Something an extension has shown or changed.
pub struct ExtensionUpdate {
    pub extension: String,
    pub room_id: Option<String>,
    /// `look`, `effect`, `voice`, `window`, `toast`, `note`, `draft`, `stopped`, `changed`.
    pub kind: String,
    pub json: String,
}

pub struct ExtensionJournalEntry {
    pub ts: i64,
    /// `log`, `error`, `fetch`, `send`, `react`.
    pub kind: String,
    pub text: String,
}

struct App {
    ext: Extensions,
    language: Mutex<String>,
    /// Carries new messages of the current account.
    messages: Mutex<Option<JoinHandle<()>>>,
    /// Files from the catalogue shown to the person and not installed yet, by id.
    offers: Mutex<HashMap<String, Offer>>,
}

static APP: OnceLock<App> = OnceLock::new();

fn app() -> R<&'static App> {
    APP.get()
        .ok_or_else(|| CoreError::new(CoreErrorKind::Extension, "extensions are not opened"))
}

fn lock<T>(m: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// Reads the list and starts what is turned on. Repeated calls only change the language.
#[frb(sync)]
pub fn extensions_open(data_dir: String, language: String) {
    let app = APP.get_or_init(|| App {
        ext: Extensions::open(Path::new(&data_dir), &language),
        language: Mutex::new(language.clone()),
        messages: Mutex::new(None),
        offers: Mutex::default(),
    });
    *lock(&app.language) = language.clone();
    app.ext.set_language(&language);
}

pub fn extensions_updates(sink: StreamSink<ExtensionUpdate>) -> R<()> {
    let mut updates = app()?.ext.subscribe();
    runtime().spawn(async move {
        loop {
            let u = match updates.recv().await {
                Ok(u) => ExtensionUpdate {
                    extension: u.extension,
                    room_id: u.room_id,
                    kind: u.kind,
                    json: u.json,
                },
                Err(RecvError::Lagged(_)) => continue,
                Err(RecvError::Closed) => return,
            };
            if sink.add(u).is_err() {
                return;
            }
        }
    });
    Ok(())
}

/// The account whose chats extensions work in.
#[frb(sync)]
pub fn extensions_set_account(client: &KokshaClient) -> R<()> {
    let app = app()?;
    let client = client.core();
    let mut fresh = client.fresh_messages();
    let ext = app.ext.clone();
    let messages = runtime().spawn(async move {
        loop {
            match fresh.recv().await {
                Ok(m) => ext.message(&m),
                Err(RecvError::Lagged(_)) => {}
                Err(RecvError::Closed) => return,
            }
        }
    });
    if let Some(old) = lock(&app.messages).replace(messages) {
        old.abort();
    }
    app.ext.set_chats_of_account(Some(Arc::new(client)));
    Ok(())
}

#[frb(sync)]
pub fn extensions_no_account() {
    let Some(app) = APP.get() else { return };
    if let Some(old) = lock(&app.messages).take() {
        old.abort();
    }
    app.ext.set_chats_of_account(None);
}

/// The interface has been working for a while: the start has not failed.
#[frb(sync)]
pub fn extensions_started() -> R<()> {
    app()?.ext.started();
    Ok(())
}

/// Extensions wait because the previous start of the app has failed.
#[frb(sync)]
pub fn extensions_held() -> bool {
    APP.get().is_some_and(|a| a.ext.held())
}

#[frb(sync)]
pub fn extensions_release() -> R<()> {
    app()?.ext.release()
}

#[frb(sync)]
pub fn extensions_list() -> R<Vec<ExtensionItem>> {
    let app = app()?;
    let language = lock(&app.language).clone();
    let all = app.ext.list().into_iter();
    Ok(all.map(|i| item(i, &language)).collect())
}

/// What is in a file, without installing it.
#[frb(sync)]
pub fn extension_inspect(source: String) -> R<ExtensionItem> {
    let app = app()?;
    let language = lock(&app.language).clone();
    Ok(item(app.ext.inspect(&source, None)?, &language))
}

/// Installs a file for this device only; it stays off until `extension_allow`.
#[frb(sync)]
pub fn extension_install(source: String) -> R<String> {
    app()?.ext.install(&source, None)
}

// --- the catalogue -------------------------------------------------------------------------------

/// `None`: the server has no catalogue.
pub async fn extension_catalogue(client: &KokshaClient) -> R<Option<Vec<PublicExtension>>> {
    let language = lock(&app()?.language).clone();
    let c = client.core();
    let all = on_core(async move { c.extension_catalogue().await }).await?;
    Ok(all.map(|all| all.into_iter().map(|l| public(l, &language)).collect()))
}

/// Downloads a file, checks who has published it and tells what it needs. `allowed`: the person has
/// already agreed to the same for the installed version.
pub async fn extension_offer(
    client: &KokshaClient,
    owner: String,
    name: String,
) -> R<ExtensionItem> {
    let app = app()?;
    let known = app.ext.known(&owner, &name);
    let c = client.core();
    let offer = on_core(async move { c.extension_offer(&owner, &name, &known).await }).await?;
    let found = app
        .ext
        .inspect(&offer.source, Some(&offer.publisher.address))?;
    let language = lock(&app.language).clone();
    let item = item(found, &language);
    lock(&app.offers).insert(item.id.clone(), offer);
    Ok(item)
}

/// Installs what `extension_offer` has shown.
#[frb(sync)]
pub fn extension_install_offer(id: String) -> R<String> {
    let app = app()?;
    let offer = lock(&app.offers)
        .remove(&id)
        .ok_or_else(|| CoreError::new(CoreErrorKind::Extension, "it has not been downloaded"))?;
    app.ext.install(&offer.source, Some(&offer.publisher))
}

/// Looks for new versions and turns off what was withdrawn; the list says what has changed.
pub async fn extensions_check(client: &KokshaClient) -> R<()> {
    let ext = app()?.ext.clone();
    let c = client.core();
    on_core(async move { c.check_extensions(&ext).await }).await
}

/// Publishes an installed extension for everyone as one of `owner`: oneself or someone who has
/// made this person a helper.
pub async fn extension_publish(client: &KokshaClient, id: String, owner: String) -> R<()> {
    let source = app()?
        .ext
        .source(&id)
        .ok_or_else(|| CoreError::new(CoreErrorKind::Extension, "there is no such extension"))?;
    let c = client.core();
    on_core(async move { c.publish_extension(&source, &owner).await }).await
}

pub async fn extension_set_helpers(
    client: &KokshaClient,
    name: String,
    helpers: Vec<String>,
) -> R<()> {
    let c = client.core();
    on_core(async move { c.set_extension_helpers(&name, &helpers).await }).await
}

pub async fn extension_unpublish(client: &KokshaClient, name: String) -> R<()> {
    let c = client.core();
    on_core(async move { c.unpublish_extension(&name).await }).await
}

/// For the administrator of the server.
pub async fn extension_withdraw(client: &KokshaClient, owner: String, name: String) -> R<()> {
    let c = client.core();
    on_core(async move { c.withdraw_extension(&owner, &name).await }).await
}

fn public(l: Listed, language: &str) -> PublicExtension {
    PublicExtension {
        id: format!("{}/{}", l.owner, l.name),
        title: l.title.get(language).to_owned(),
        description: l.description.get(language).to_owned(),
        owner: l.owner,
        name: l.name,
        icon: l.icon,
        version: l.version,
        at: l.at,
        helpers: l.helpers,
    }
}

#[frb(sync)]
pub fn extension_remove(id: String) -> R<()> {
    app()?.ext.remove(&id)
}

/// The person has read the window with the permissions and pressed "Allow".
#[frb(sync)]
pub fn extension_allow(id: String, consent: String) -> R<()> {
    app()?.ext.allow(&id, &consent)
}

#[frb(sync)]
pub fn extension_enable(id: String, on: bool) -> R<()> {
    app()?.ext.enable(&id, on)
}

/// The switch in the title bar: a paused extension does not run, but stays turned on.
#[frb(sync)]
pub fn extension_pause(id: String, on: bool) -> R<()> {
    app()?.ext.pause(&id, on)
}

#[frb(sync)]
pub fn extension_show_switch(id: String, on: bool) -> R<()> {
    app()?.ext.show_switch(&id, on)
}

#[frb(sync)]
pub fn extension_set_chats(id: String, all: bool, chats: Vec<String>) -> R<()> {
    app()?.ext.set_chats(&id, all, chats)
}

/// `value` is JSON.
#[frb(sync)]
pub fn extension_set_value(id: String, key: String, value: String) -> R<()> {
    app()?.ext.set_value(&id, &key, parsed(&value)?)
}

/// A press in the window of an extension; `args` is a JSON array.
#[frb(sync)]
pub fn extension_ui(id: String, call: u32, args: String) -> R<()> {
    app()?.ext.ui(&id, call.into(), parsed(&args)?);
    Ok(())
}

/// `button`, `call` or `close`; `value` is JSON.
#[frb(sync)]
pub fn extension_event(id: String, kind: String, value: String) -> R<()> {
    app()?.ext.event(&id, &kind, parsed(&value)?);
    Ok(())
}

#[frb(sync)]
pub fn extension_command(id: String, room_id: String, name: String, args: String) -> R<()> {
    app()?.ext.command(&id, &room_id, &name, &args);
    Ok(())
}

/// An item of the extension in the menu of a message. `false`: this message is not for extensions.
#[frb(sync)]
pub fn extension_action(
    client: &KokshaClient,
    id: String,
    action: String,
    event_id: String,
) -> R<bool> {
    let Some(message) = client.core().message_for_extension(&event_id)? else {
        return Ok(false);
    };
    app()?.ext.action(&id, &action, message);
    Ok(true)
}

#[frb(sync)]
pub fn extension_journal(id: String) -> R<Vec<ExtensionJournalEntry>> {
    let all = app()?.ext.journal(&id).into_iter();
    Ok(all
        .map(|e| ExtensionJournalEntry {
            ts: e.ts,
            kind: e.kind,
            text: e.text,
        })
        .collect())
}

#[frb(sync)]
pub fn extension_source(id: String) -> R<Option<String>> {
    Ok(app()?.ext.source(&id))
}

fn parsed(json: &str) -> R<serde_json::Value> {
    serde_json::from_str(json).map_err(|e| CoreError::new(CoreErrorKind::Extension, e.to_string()))
}

fn item(i: Item, language: &str) -> ExtensionItem {
    let say = |t: &Text| t.get(language).to_owned();
    let entry = |id: &str, icon: &str, title: &Text| ExtensionEntry {
        id: id.to_owned(),
        icon: icon.to_owned(),
        title: say(title),
    };
    let m = &i.manifest;
    let buttons = |place: Place| {
        m.buttons
            .iter()
            .filter(|b| b.place == place)
            .map(|b| entry(&b.id, &b.icon, &b.title))
            .collect()
    };
    let option = |o: &Choice| ExtensionOption {
        value: o.value.clone(),
        title: say(&o.title),
    };
    let mut permissions = m.permissions.clone();
    permissions.sort_unstable();
    permissions.dedup();
    ExtensionItem {
        origin: match i.origin {
            Origin::Official => ExtensionOrigin::Official,
            Origin::Own => ExtensionOrigin::Own,
            Origin::Public => ExtensionOrigin::Public,
        },
        publisher: i.publisher,
        name: say(&m.name),
        icon: m.icon.clone(),
        version: m.version.clone(),
        description: say(&m.description),
        permissions: permissions.into_iter().map(permission).collect(),
        hosts: m.hosts.clone(),
        consent: m.consent(),
        enabled: i.enabled,
        allowed: i.allowed,
        running: i.running,
        paused: i.paused,
        toggle: switch(m, &i.values, language),
        toggle_shown: !i.switch_hidden,
        problem: i.problem,
        update: i.update,
        withdrawn: i.withdrawn,
        works_in_chats: m.works_in_chats(),
        leaks_chats: m.leaks_chats(),
        all_chats: i.all_chats,
        chats: i.chats,
        fields: m
            .settings
            .iter()
            .map(|f| ExtensionField {
                key: f.key.clone(),
                kind: match f.kind {
                    FieldKind::Toggle => ExtensionFieldKind::Toggle,
                    FieldKind::Text => ExtensionFieldKind::Text,
                    FieldKind::Number => ExtensionFieldKind::Number,
                    FieldKind::Choice => ExtensionFieldKind::Choice,
                    FieldKind::Emoji => ExtensionFieldKind::Emoji,
                    FieldKind::Color => ExtensionFieldKind::Color,
                    FieldKind::Person => ExtensionFieldKind::Person,
                },
                title: say(&f.title),
                about: f.about.as_ref().map(say),
                options: f.options.iter().map(option).collect(),
                min: f.min,
                max: f.max,
                step: f.step,
                value: i
                    .values
                    .get(&f.key)
                    .cloned()
                    .unwrap_or_default()
                    .to_string(),
            })
            .collect(),
        actions: m
            .actions
            .iter()
            .map(|a| entry(&a.id, "", &a.title))
            .collect(),
        commands: m
            .commands
            .iter()
            .map(|c| entry(&c.name, "", &c.about))
            .collect(),
        call_buttons: buttons(Place::Call),
        menu_buttons: buttons(Place::Menu),
        id: i.id,
    }
}

fn switch(
    m: &Manifest,
    values: &serde_json::Map<String, serde_json::Value>,
    language: &str,
) -> ExtensionSwitch {
    let s = &m.switch;
    let emoji = |own: &str| if own.is_empty() { &m.icon } else { own }.to_owned();
    let chosen =
        |key: &str, value: &str| values.get(key).and_then(serde_json::Value::as_str) == Some(value);
    ExtensionSwitch {
        on: emoji(&s.on),
        off: emoji(&s.off),
        color: s.color.clone(),
        caps: s.caps,
        words: s
            .words
            .as_ref()
            .filter(|w| chosen(&w.setting, &w.value))
            .map(|w| {
                (
                    w.off.get(language).to_owned(),
                    w.on.get(language).to_owned(),
                )
            }),
    }
}

fn permission(p: Permission) -> ExtensionPermission {
    match p {
        Permission::Look => ExtensionPermission::Look,
        Permission::Voice => ExtensionPermission::Voice,
        Permission::Control => ExtensionPermission::Control,
        Permission::ChatAction => ExtensionPermission::ChatAction,
        Permission::ChatRead => ExtensionPermission::ChatRead,
        Permission::ChatReact => ExtensionPermission::ChatReact,
        Permission::ChatSend => ExtensionPermission::ChatSend,
        Permission::DrawingsLocal => ExtensionPermission::DrawingsLocal,
    }
}
