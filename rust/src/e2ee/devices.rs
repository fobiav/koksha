//! Other people's devices: keys from the server are checked along the chain "identity key → profile
//! → device signing key → Olm keys".

use koksha_proto::encoding::parse_ed25519;
use koksha_proto::keys::{KeysQueryRequest, KeysQueryResponse};
use koksha_proto::user::SignedProfile;

use super::Machine;
use crate::error::{CoreError, CoreResult};
use crate::net::Method;
use crate::store::{DeviceRow, now_ms};

/// How long a device list counts as fresh: a new device of the other person starts getting keys
/// within a minute.
const DEVICES_TTL_MS: i64 = 60 * 1000;

fn fresh_key(user: &str) -> String {
    format!("devices.at.{user}")
}

impl Machine {
    /// All devices of the members except this one. Stale lists are read again.
    pub(super) async fn devices_for(&self, members: &[String]) -> CoreResult<Vec<DeviceRow>> {
        let now = now_ms();
        let mut stale = Vec::new();
        for u in members {
            if self
                .store
                .kv_i64(&fresh_key(u))?
                .is_none_or(|at| now - at > DEVICES_TTL_MS)
            {
                stale.push(u.clone());
            }
        }
        if !stale.is_empty() {
            self.refresh_devices(&stale).await?;
        }
        let mut out = Vec::new();
        for u in members {
            out.extend(
                self.store
                    .devices(u)?
                    .into_iter()
                    .filter(|d| !(d.user == self.me.user && d.device_id == self.me.device_id)),
            );
        }
        Ok(out)
    }

    /// Verification code of the conversation between this device and the other person's; empty if
    /// their key is not known yet.
    pub fn verify_code(&self, user: &str, device_id: &str) -> Vec<String> {
        let Some(other) = self.store.devices(user).ok().and_then(|l| {
            l.into_iter()
                .find(|d| d.device_id == device_id)
                .map(|d| d.ed25519)
        }) else {
            return Vec::new();
        };
        let mut keys = [self.ed_key(), other];
        keys.sort();
        crate::crypto::emoji_code("koksha secret chat", keys.concat().as_bytes())
    }

    /// Reads and checks the devices of users again. Those whose profile could not be read keep the
    /// previous list; the last such error is returned.
    pub async fn refresh_devices(&self, users: &[String]) -> CoreResult<Option<CoreError>> {
        let mut missed = None;
        let resp: KeysQueryResponse = self
            .api
            .send(
                Method::POST,
                &["keys", "query"],
                &KeysQueryRequest {
                    users: users.to_vec(),
                },
            )
            .await?;
        for user in users {
            let profile = match self.api.get::<SignedProfile>(&["users", user], &[]).await {
                Ok(p) => p,
                Err(e) => {
                    missed = Some(e);
                    continue;
                }
            };
            if profile.user != *user || profile.verify().is_err() {
                continue;
            }
            match self.store.known_identity(user)? {
                // The identity key changed without a record of a move: do not trust it.
                Some(k) if k != profile.identity_key => continue,
                Some(_) => {}
                None => self.store.remember_identity(user, &profile.identity_key)?,
            }
            let rows: Vec<DeviceRow> = resp
                .devices
                .get(user)
                .into_iter()
                .flatten()
                .filter(|k| k.user == *user)
                .filter(|k| {
                    profile
                        .devices
                        .iter()
                        .find(|d| d.device_id == k.device_id)
                        .and_then(|d| parse_ed25519(&d.signing_key).ok())
                        .is_some_and(|vk| k.verify(&vk).is_ok())
                })
                .map(|k| DeviceRow {
                    user: k.user.clone(),
                    device_id: k.device_id.clone(),
                    curve25519: k.curve25519.clone(),
                    ed25519: k.ed25519.clone(),
                })
                .collect();
            self.store.replace_devices(user, &rows)?;
            // No keys yet, the person is just signing up: ask again at the next message, otherwise
            // they will not be able to read it.
            if !rows.is_empty() {
                self.store.kv_set_i64(&fresh_key(user), now_ms())?;
            }
        }
        Ok(missed)
    }
}
