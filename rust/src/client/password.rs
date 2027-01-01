//! Changing the password (spec 03 §3.1). Two things are encrypted with it: the copy of the identity
//! key, which goes to the server in the same request, and the backup of room keys.

use koksha_proto::auth::{ChangePasswordRequest, KdfParams};
use koksha_proto::encoding::b64_encode;

use super::Client;
use crate::account::{Session, current_auth_secret, forget_devices, other_device_ids};
use crate::crypto::{derive_password_keys, random_bytes, seal_identity};
use crate::error::CoreResult;
use crate::journal;
use crate::net::Method;

impl Client {
    /// The other devices are logged out. Returns the session with the new backup key.
    pub async fn change_password(
        &self,
        session: &Session,
        old: &str,
        new: &str,
    ) -> CoreResult<Session> {
        let auth = current_auth_secret(session, old).await?;
        let salt = random_bytes::<16>();
        let kdf = KdfParams::default();
        let keys = derive_password_keys(new, &salt, &kdf)?;
        let others = other_device_ids(session).await?;
        // What only the backup has must not be lost together with the old key.
        let crypto = &self.inner.crypto;
        let restored = crypto.restore_backup().await?;
        self.retry_decrypt(&restored)?;
        self.inner
            .api
            .call(
                Method::PUT,
                &["account", "password"],
                Some(&ChangePasswordRequest {
                    auth_secret: b64_encode(&auth),
                    new_salt: b64_encode(&salt),
                    new_kdf: kdf,
                    new_auth_secret: b64_encode(&keys.auth_secret),
                    key_backup: seal_identity(&keys.backup_key, &self.inner.identity_key.seed())?,
                }),
            )
            .await?;
        // The password has already changed: what follows does not undo it.
        crypto.set_backup_key(keys.backup_key)?;
        self.backup_soon();
        if let Err(e) = forget_devices(session, &others).await {
            journal::add("Account", format!("old devices stay in the profile: {e}"));
        }
        Ok(Session {
            backup_key: b64_encode(&keys.backup_key),
            ..session.clone()
        })
    }
}
