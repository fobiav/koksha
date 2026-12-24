//! Server administration from the app (spec 03 §3.12): settings, users and
//! known servers. The home server answers only its administrators.

use std::collections::BTreeMap;

use koksha_deploy::params::ParamKind;
use koksha_proto::admin as wire;
use koksha_proto::discovery::RegistrationMode;

use super::Client;
use crate::error::CoreResult;
use crate::net::Method;

/// How a setting is shown and edited.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ServerSettingKind {
    Text,
    Number,
    /// `on` or `off`.
    Switch,
    /// One of `choices`.
    Choice,
    /// The value is never returned, only whether it is set.
    Secret,
    /// Comma-separated values.
    List,
}

impl From<wire::SettingKind> for ServerSettingKind {
    fn from(k: wire::SettingKind) -> Self {
        match k {
            wire::SettingKind::Text => Self::Text,
            wire::SettingKind::Number => Self::Number,
            wire::SettingKind::Switch => Self::Switch,
            wire::SettingKind::Choice => Self::Choice,
            wire::SettingKind::Secret => Self::Secret,
            wire::SettingKind::List => Self::List,
        }
    }
}

/// The same for a setting of the installer.
pub(crate) fn param_kind(k: ParamKind) -> (ServerSettingKind, Vec<String>) {
    let kind = match k {
        ParamKind::Text => ServerSettingKind::Text,
        ParamKind::Number => ServerSettingKind::Number,
        ParamKind::Switch => ServerSettingKind::Switch,
        ParamKind::Secret => ServerSettingKind::Secret,
        ParamKind::List => ServerSettingKind::List,
        ParamKind::Choice(c) => {
            return (
                ServerSettingKind::Choice,
                c.iter().map(|s| (*s).to_owned()).collect(),
            );
        }
    };
    (kind, Vec::new())
}

/// A server setting that can be changed from the app.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerSettingItem {
    pub key: String,
    pub help: String,
    pub kind: ServerSettingKind,
    pub value: String,
    /// Whether a non-empty value is set (for secrets).
    pub set: bool,
    pub choices: Vec<String>,
}

/// A user of the server as its administrator sees them.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerUserItem {
    pub username: String,
    pub display_name: String,
    pub created_at: i64,
    pub last_seen: Option<i64>,
    /// Bytes uploaded.
    pub files: i64,
    pub admin: bool,
    /// Sign-in is closed.
    pub disabled: bool,
    /// May create one-time invites.
    pub can_invite: bool,
}

/// A server this one exchanges messages with.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct KnownServerItem {
    pub domain: String,
    /// Anyone can register there.
    pub open: bool,
    pub last_ok_at: Option<i64>,
    /// Not answering since, ms.
    pub down_since: Option<i64>,
    /// Keeps copies of accounts from other servers.
    pub mirrors: bool,
    /// Fetches Telegram stickers for other servers.
    pub telegram: bool,
    /// The owner trusts it.
    pub trusted: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct KnownServerList {
    pub servers: Vec<KnownServerItem>,
    /// Accounts from other servers that keep their copy here.
    pub mirrors_here: u32,
    /// Own users that have a backup server.
    pub backed_up: u32,
}

/// A new value for a setting; `None` restores the one from the installation.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ServerSettingChange {
    pub key: String,
    pub value: Option<String>,
}

fn setting_items(r: wire::ServerSettings) -> Vec<ServerSettingItem> {
    r.settings
        .into_iter()
        .map(|s| ServerSettingItem {
            key: s.key,
            help: s.help,
            kind: s.kind.into(),
            value: s.value,
            set: s.set,
            choices: s.choices,
        })
        .collect()
}

impl Client {
    pub async fn admin_settings(&self) -> CoreResult<Vec<ServerSettingItem>> {
        let r: wire::ServerSettings = self.inner.api.get(&["admin", "settings"], &[]).await?;
        Ok(setting_items(r))
    }

    /// Saves new values. The server restarts to apply them, so the connection
    /// drops for a second or two.
    pub async fn set_admin_settings(&self, changes: Vec<ServerSettingChange>) -> CoreResult<()> {
        let values: BTreeMap<String, Option<String>> =
            changes.into_iter().map(|c| (c.key, c.value)).collect();
        self.inner
            .api
            .call(
                Method::PUT,
                &["admin", "settings"],
                Some(&wire::SetServerSettings { values }),
            )
            .await
    }

    pub async fn admin_users(&self) -> CoreResult<Vec<ServerUserItem>> {
        let r: wire::ServerUsers = self.inner.api.get(&["admin", "users"], &[]).await?;
        Ok(r.users
            .into_iter()
            .map(|u| ServerUserItem {
                username: u.username,
                display_name: u.display_name,
                created_at: u.created_at,
                last_seen: u.last_seen,
                files: i64::try_from(u.files).unwrap_or(i64::MAX),
                admin: u.admin,
                disabled: u.disabled,
                can_invite: u.can_invite,
            })
            .collect())
    }

    /// Grants or removes admin rights, closes or opens sign-in, allows or forbids one-time
    /// invites; `None` keeps as is.
    pub async fn set_admin_user(
        &self,
        username: &str,
        admin: Option<bool>,
        disabled: Option<bool>,
        can_invite: Option<bool>,
    ) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::PUT,
                &["admin", "users", username],
                Some(&wire::SetServerUser {
                    admin,
                    disabled,
                    can_invite,
                }),
            )
            .await
    }

    pub async fn admin_servers(&self) -> CoreResult<KnownServerList> {
        let r: wire::KnownServers = self.inner.api.get(&["admin", "servers"], &[]).await?;
        Ok(KnownServerList {
            servers: r
                .servers
                .into_iter()
                .map(|s| KnownServerItem {
                    domain: s.domain,
                    open: s.registration == Some(RegistrationMode::Open),
                    last_ok_at: s.last_ok_at,
                    down_since: s.down_since,
                    mirrors: s.mirrors,
                    telegram: s.telegram,
                    trusted: s.trusted,
                })
                .collect(),
            mirrors_here: r.mirrors_here,
            backed_up: r.backed_up,
        })
    }

    /// Introduces the home server to another one by its domain.
    pub async fn add_known_server(&self, domain: &str) -> CoreResult<()> {
        self.inner
            .api
            .call(
                Method::POST,
                &["admin", "servers"],
                Some(&wire::AddServerRequest {
                    domain: domain.trim().to_owned(),
                }),
            )
            .await
    }
}
