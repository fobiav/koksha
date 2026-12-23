//! Long outages of the home server: since when it has not answered and
//! whether the backup server can take the account over (spec 09 §9.4).

use koksha_proto::ServerInfo;
use koksha_proto::account::MeResponse;

use super::Client;
use crate::account::resolve_server;
use crate::error::CoreResult;
use crate::store::now_ms;

/// First failed connection in a row, ms.
const DOWN_SINCE: &str = "home.down_since";
/// Backup server as of the last connection.
const BACKUP_SERVER: &str = "home.backup_server";

/// What is known about the outage without asking anyone.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Outage {
    /// Not answering since, ms.
    pub since: i64,
    /// Domain of the backup server; `None` — there was none.
    pub backup: Option<String>,
}

impl Client {
    pub(super) fn note_home_down(&self) {
        let s = &self.inner.store;
        if matches!(s.kv_i64(DOWN_SINCE), Ok(None)) {
            let _ = s.kv_set_i64(DOWN_SINCE, now_ms());
        }
    }

    pub(super) fn note_home_up(&self) {
        let _ = self.inner.store.kv_delete(DOWN_SINCE);
    }

    /// Remembers the backup server: once the home one is gone there is nobody to ask.
    pub(super) async fn refresh_backup_server(&self) -> CoreResult<()> {
        let me: MeResponse = self.inner.api.get(&["me"], &[]).await?;
        let s = &self.inner.store;
        match me.backup_server {
            // A copy that never arrived cannot help.
            Some(b) if b.synced_at.is_some() => s.kv_set(BACKUP_SERVER, b.server.as_bytes()),
            _ => s.kv_delete(BACKUP_SERVER),
        }
    }

    /// The current outage of the home server, if there is one.
    pub fn outage(&self) -> CoreResult<Option<Outage>> {
        let s = &self.inner.store;
        let Some(since) = s.kv_i64(DOWN_SINCE)? else {
            return Ok(None);
        };
        let backup = s
            .kv_get(BACKUP_SERVER)?
            .and_then(|v| String::from_utf8(v).ok());
        Ok(Some(Outage { since, backup }))
    }

    /// The backup server answers while the home one does not: it is the home
    /// server that is down, not the network of this device.
    pub async fn can_use_backup(&self) -> bool {
        let Ok(Some(Outage {
            backup: Some(backup),
            ..
        })) = self.outage()
        else {
            return false;
        };
        if resolve_server(&backup).await.is_err() {
            return false;
        }
        let home: CoreResult<ServerInfo> = self.inner.api.get_root("api/info").await;
        home.is_err()
    }
}
