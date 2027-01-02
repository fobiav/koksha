//! The header of an extension: who it is and what it needs. The app shows and checks only what is
//! written here, so the code cannot ask for more than the person has seen.

use std::collections::{BTreeMap, HashSet};

use serde::{Deserialize, Serialize};
use serde_json::Value;

/// The version of the interface between the app and extensions.
pub const API: u32 = 1;

/// The whole file of an extension.
pub const SOURCE_MAX: usize = 1 << 20;

const OPENING: &str = "/* koksha-extension";

/// Text in one language or in several: `"Clown"` or `{"en": "Clown", "ru": "Клоун"}`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(untagged)]
pub enum Text {
    One(String),
    Many(BTreeMap<String, String>),
}

impl Text {
    pub fn get(&self, language: &str) -> &str {
        match self {
            Self::One(t) => t,
            Self::Many(all) => all
                .get(language)
                .or_else(|| all.get("en"))
                .or_else(|| all.values().next())
                .map_or("", String::as_str),
        }
    }

    pub(crate) fn check(&self, what: &str, max: usize) -> Result<(), String> {
        let each: Vec<&String> = match self {
            Self::One(t) => vec![t],
            Self::Many(all) => all.values().collect(),
        };
        if each.is_empty() || each.iter().any(|t| t.trim().is_empty()) {
            return Err(format!("{what} is empty"));
        }
        if each
            .iter()
            .any(|t| t.chars().count() > max || t.chars().any(char::is_control))
        {
            return Err(format!(
                "{what} is longer than {max} characters or has line breaks"
            ));
        }
        Ok(())
    }
}

/// What the person allows.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
pub enum Permission {
    /// Colours, font, background, effects over the app.
    #[serde(rename = "look")]
    Look,
    /// Turning the knobs of the own voice in calls; the sound itself is never given.
    #[serde(rename = "voice")]
    Voice,
    /// How remote control looks and is sent, and its numbers; never control itself.
    #[serde(rename = "control")]
    Control,
    /// The message whose menu item was pressed.
    #[serde(rename = "chat.action")]
    ChatAction,
    /// New messages of the chosen chats.
    #[serde(rename = "chat.read")]
    ChatRead,
    #[serde(rename = "chat.react")]
    ChatReact,
    #[serde(rename = "chat.send")]
    ChatSend,
    /// The app shows the drawings over the stream of the person to other programs of this computer,
    /// by a secret link. The extension itself gets neither the drawings nor the link.
    #[serde(rename = "drawings.local")]
    DrawingsLocal,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum FieldKind {
    Toggle,
    Text,
    Number,
    Choice,
    Emoji,
    Color,
    Person,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Choice {
    pub value: String,
    pub title: Text,
}

/// A setting the app shows on the page of the extension.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Field {
    pub key: String,
    #[serde(rename = "type")]
    pub kind: FieldKind,
    pub title: Text,
    #[serde(default)]
    pub about: Option<Text>,
    #[serde(default)]
    pub default: Value,
    #[serde(default)]
    pub options: Vec<Choice>,
    #[serde(default)]
    pub min: Option<f64>,
    #[serde(default)]
    pub max: Option<f64>,
    #[serde(default)]
    pub step: Option<f64>,
}

impl Field {
    /// The value or, if it does not fit the field, the default.
    pub fn fit(&self, value: Option<&Value>) -> Value {
        value
            .filter(|v| self.fits(v))
            .cloned()
            .unwrap_or_else(|| self.fallback())
    }

    pub fn fits(&self, v: &Value) -> bool {
        match self.kind {
            FieldKind::Toggle => v.is_boolean(),
            FieldKind::Text | FieldKind::Emoji | FieldKind::Color => {
                v.as_str().is_some_and(|s| s.len() <= 2000)
            }
            FieldKind::Number => v.as_f64().is_some_and(|n| {
                n >= self.min.unwrap_or(f64::MIN) && n <= self.max.unwrap_or(f64::MAX)
            }),
            FieldKind::Choice => self.options.iter().any(|o| Some(&*o.value) == v.as_str()),
            // An address; the extension gets only a nickname made of it.
            FieldKind::Person => v.is_string() || v.is_null(),
        }
    }

    fn fallback(&self) -> Value {
        if self.kind != FieldKind::Person && self.fits(&self.default) {
            return self.default.clone();
        }
        match self.kind {
            FieldKind::Toggle => false.into(),
            FieldKind::Number => self.min.unwrap_or(0.0).into(),
            FieldKind::Choice => self
                .options
                .first()
                .map_or(Value::Null, |o| o.value.clone().into()),
            FieldKind::Person => Value::Null,
            FieldKind::Text | FieldKind::Emoji | FieldKind::Color => "".into(),
        }
    }
}

/// An item in the menu of a message.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct MenuAction {
    pub id: String,
    pub title: Text,
}

/// `/name text` in the message field.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SlashCommand {
    pub name: String,
    pub about: Text,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Place {
    /// Next to the buttons of a call.
    Call,
    /// In the side menu.
    Menu,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ExtraButton {
    pub id: String,
    pub place: Place,
    /// An emoji.
    pub icon: String,
    pub title: Text,
}

/// The switch in the title bar as two words instead of the emoji, while a setting of the extension
/// has a certain value.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SwitchWords {
    pub setting: String,
    pub value: String,
    pub on: Text,
    pub off: Text,
}

/// How the switch in the title bar looks. Without it the switch is the icon of the extension.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields, default)]
pub struct Switch {
    /// Emoji while the extension works and while it is paused; empty: the icon.
    pub on: String,
    pub off: String,
    /// `#rrggbb`: the switch and the mark of the app while the extension works.
    pub color: Option<String>,
    /// The name of the app in capitals while the extension works.
    pub caps: bool,
    pub words: Option<SwitchWords>,
}

impl Switch {
    fn check(&self, settings: &[Field]) -> Result<(), String> {
        if [&self.on, &self.off].iter().any(|e| e.chars().count() > 8) {
            return Err("\"on\" and \"off\" of the switch are one emoji each".into());
        }
        let color = |c: &str| {
            c.strip_prefix('#')
                .is_some_and(|h| h.len() == 6 && h.bytes().all(|b| b.is_ascii_hexdigit()))
        };
        if self.color.as_deref().is_some_and(|c| !color(c)) {
            return Err("the colour of the switch looks like #e5352b".into());
        }
        let Some(w) = &self.words else { return Ok(()) };
        w.on.check("the word of the switch", 14)?;
        w.off.check("the word of the switch", 14)?;
        if !settings
            .iter()
            .any(|f| f.key == w.setting && f.fits(&w.value.clone().into()))
        {
            return Err(format!("the switch needs the setting \"{}\"", w.setting));
        }
        Ok(())
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Manifest {
    pub api: u32,
    pub id: String,
    pub name: Text,
    pub version: String,
    pub description: Text,
    /// An emoji.
    #[serde(default)]
    pub icon: String,
    #[serde(default)]
    pub permissions: Vec<Permission>,
    /// Sites it may reach, exact names.
    #[serde(default)]
    pub hosts: Vec<String>,
    #[serde(default)]
    pub settings: Vec<Field>,
    #[serde(default)]
    pub actions: Vec<MenuAction>,
    #[serde(default)]
    pub commands: Vec<SlashCommand>,
    #[serde(default)]
    pub buttons: Vec<ExtraButton>,
    #[serde(default)]
    pub switch: Switch,
}

fn is_slug(s: &str) -> bool {
    (2..=40).contains(&s.len())
        && s.bytes()
            .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-')
        && !s.starts_with('-')
}

fn is_key(s: &str) -> bool {
    (1..=40).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_')
}

/// A public name, not an address and not a name of the home network.
fn is_host(s: &str) -> bool {
    let labels: Vec<&str> = s.split('.').collect();
    let last = labels.last().copied().unwrap_or("");
    s.len() <= 253
        && labels.len() >= 2
        && labels.iter().all(|l| {
            (1..=63).contains(&l.len())
                && !l.starts_with('-')
                && !l.ends_with('-')
                && l.bytes()
                    .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-')
        })
        && last.bytes().any(|b| b.is_ascii_alphabetic())
        && !["local", "localhost", "internal", "lan", "home", "arpa"].contains(&last)
}

fn no_repeats<'a>(what: &str, items: impl Iterator<Item = &'a String>) -> Result<(), String> {
    let mut seen = HashSet::new();
    for i in items {
        if !seen.insert(i) {
            return Err(format!("{what} \"{i}\" is repeated"));
        }
    }
    Ok(())
}

/// `1.2.3` as numbers.
pub fn version_parts(v: &str) -> Option<(u32, u32, u32)> {
    let mut parts = v.split('.').map(|p| {
        let digits = !p.is_empty() && p.len() <= 6 && p.bytes().all(|b| b.is_ascii_digit());
        digits.then(|| p.parse().ok()).flatten()
    });
    let version = (parts.next()??, parts.next()??, parts.next()??);
    parts.next().is_none().then_some(version)
}

impl Manifest {
    /// Reads the header of a file. An error is a text for the author of the extension.
    pub fn parse(source: &str) -> Result<Self, String> {
        if source.len() > SOURCE_MAX {
            return Err(format!("the file is larger than {} KB", SOURCE_MAX / 1024));
        }
        let header = source
            .trim_start_matches('\u{feff}')
            .trim_start()
            .strip_prefix(OPENING)
            .and_then(|s| s.split_once("*/"))
            .map(|(h, _)| h)
            .ok_or_else(|| format!("the file must begin with \"{OPENING}\" and a JSON header"))?;
        let m: Self = serde_json::from_str(header).map_err(|e| format!("the header: {e}"))?;
        m.check()?;
        Ok(m)
    }

    fn check(&self) -> Result<(), String> {
        if self.api != API {
            return Err(format!(
                "\"api\" is {}, this version of the app knows {API}",
                self.api
            ));
        }
        if !is_slug(&self.id) {
            return Err("\"id\" is 2-40 characters a-z, 0-9 and \"-\"".into());
        }
        if version_parts(&self.version).is_none() {
            return Err("\"version\" looks like 1.0.0".into());
        }
        self.name.check("the name", 60)?;
        self.description.check("the description", 300)?;
        if self.icon.chars().count() > 8 {
            return Err("the icon is one emoji".into());
        }
        if let Some(h) = self.hosts.iter().find(|h| !is_host(h)) {
            return Err(format!(
                "\"{h}\" is not a public site name, write it like api.example.com"
            ));
        }
        if self.hosts.len() > 10
            || self.settings.len() > 40
            || self.actions.len() > 5
            || self.commands.len() > 10
            || self.buttons.len() > 5
        {
            return Err("too many hosts, settings, actions, commands or buttons".into());
        }
        no_repeats("the setting", self.settings.iter().map(|f| &f.key))?;
        no_repeats("the action", self.actions.iter().map(|a| &a.id))?;
        no_repeats("the command", self.commands.iter().map(|c| &c.name))?;
        no_repeats("the button", self.buttons.iter().map(|b| &b.id))?;
        for f in &self.settings {
            if !is_key(&f.key) {
                return Err(format!("the key \"{}\" is not letters and digits", f.key));
            }
            f.title.check(&format!("the title of \"{}\"", f.key), 80)?;
            if f.kind == FieldKind::Choice && f.options.is_empty() {
                return Err(format!("the setting \"{}\" has no options", f.key));
            }
        }
        let titled = self
            .actions
            .iter()
            .map(|a| (&a.id, &a.title))
            .chain(self.buttons.iter().map(|b| (&b.id, &b.title)));
        for (id, title) in titled {
            if !is_key(id) {
                return Err(format!("the id \"{id}\" is not letters and digits"));
            }
            title.check(&format!("the title of \"{id}\""), 60)?;
        }
        for c in &self.commands {
            if !is_slug(&c.name) {
                return Err(format!("the command \"{}\" is not a-z, 0-9, \"-\"", c.name));
            }
            c.about.check(&format!("the text of \"/{}\"", c.name), 80)?;
        }
        self.switch.check(&self.settings)?;
        if (self.switch.color.is_some() || self.switch.caps) && !self.needs(Permission::Look) {
            return Err(
                "the colour and \"caps\" of the switch need the permission \"look\"".into(),
            );
        }
        if !self.actions.is_empty() && !self.needs(Permission::ChatAction) {
            return Err("actions need the permission \"chat.action\"".into());
        }
        Ok(())
    }

    pub fn needs(&self, p: Permission) -> bool {
        self.permissions.contains(&p)
    }

    /// Texts of whole chats could leave for a site: such chats are chosen one by one.
    pub fn leaks_chats(&self) -> bool {
        self.needs(Permission::ChatRead) && !self.hosts.is_empty()
    }

    /// Works in chats by itself, and the person chooses in which.
    pub fn works_in_chats(&self) -> bool {
        use Permission::{ChatReact, ChatRead, ChatSend};
        [ChatRead, ChatReact, ChatSend]
            .into_iter()
            .any(|p| self.needs(p))
    }

    /// Everything the person agrees to, in one line. Another line means asking again.
    pub fn consent(&self) -> String {
        let mut permissions = self.permissions.clone();
        permissions.sort_unstable();
        permissions.dedup();
        let mut hosts = self.hosts.clone();
        hosts.sort_unstable();
        hosts.dedup();
        serde_json::json!([permissions, hosts]).to_string()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(extra: &str) -> String {
        format!(
            r#"/* koksha-extension
{{"api": 1, "id": "clown", "name": {{"en": "Clown", "ru": "Клоун"}}, "version": "1.0.0",
"description": "Laughs"{extra}}}
*/
koksha.app(() => {{}})"#
        )
    }

    fn error(extra: &str) -> String {
        Manifest::parse(&file(extra)).expect_err(extra)
    }

    #[test]
    fn a_header_is_read() {
        let m = Manifest::parse(&file(
            r#", "permissions": ["chat.read", "look"], "hosts": ["api.example.com"]"#,
        ))
        .expect("parses");
        assert_eq!(m.name.get("ru"), "Клоун");
        assert_eq!(m.name.get("fr"), "Clown");
        assert!(m.leaks_chats());
        assert_eq!(m.consent(), r#"[["look","chat.read"],["api.example.com"]]"#);
    }

    #[test]
    fn mistakes_are_explained() {
        assert!(Manifest::parse("alert(1)").is_err());
        assert!(error(r#", "permissions": ["files"]"#).contains("files"));
        assert!(error(r#", "permission": []"#).contains("permission"));
        assert!(error(r#", "actions": [{"id": "x", "title": "X"}]"#).contains("chat.action"));
        assert!(error(r##", "switch": {"color": "#ff0000"}"##).contains("look"));
        assert!(
            error(r#", "permissions": ["look"], "switch": {"color": "red"}"#).contains("colour")
        );
        let words =
            r#", "switch": {"words": {"setting": "x", "value": "y", "on": "A", "off": "B"}}"#;
        assert!(error(words).contains("setting"));
        for host in [
            "localhost",
            "192.168.0.1",
            "*.example.com",
            "https://a.com",
            "nas.local",
            "a.com:8080",
            "A.com",
            "[::1]",
        ] {
            let e = error(&format!(r#", "hosts": ["{host}"]"#));
            assert!(e.contains("public"), "{host}: {e}");
        }
    }

    #[test]
    fn versions() {
        assert!(version_parts("1.10.0") > version_parts("1.9.9"));
        assert_eq!(version_parts("1.0"), None);
        assert_eq!(version_parts("1.0.0-beta"), None);
    }

    #[test]
    fn settings_keep_to_their_field() {
        let f: Field = serde_json::from_value(serde_json::json!(
            {"key": "n", "type": "number", "title": "N", "min": 1, "max": 5, "default": 3}
        ))
        .expect("field");
        assert_eq!(f.fit(Some(&9.into())), 3);
        assert_eq!(f.fit(Some(&2.into())), 2);
        assert_eq!(f.fit(None), 3);
    }
}
