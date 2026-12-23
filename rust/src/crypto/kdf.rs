//! Deriving keys from a password: Argon2id → HKDF → `auth_secret` and `backup_key`.

use argon2::{Algorithm, Argon2, Params, Version};
use hkdf::Hkdf;
use koksha_proto::auth::KdfParams;
use sha2::Sha256;

use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Keys from a password. `auth_secret` goes to the server, `backup_key` never does.
pub struct PasswordKeys {
    pub auth_secret: [u8; 32],
    pub backup_key: [u8; 32],
}

/// Derives keys with the parameters from the server. Weak parameters are rejected: otherwise a
/// substituted server could make guessing the password easier.
pub fn derive_password_keys(
    password: &str,
    salt: &[u8],
    params: &KdfParams,
) -> CoreResult<PasswordKeys> {
    if !params.is_acceptable() {
        return Err(CoreError::new(
            CoreErrorKind::Crypto,
            "the server sent Argon2 parameters that are too weak",
        ));
    }
    let argon = Argon2::new(
        Algorithm::Argon2id,
        Version::V0x13,
        Params::new(params.m, params.t, params.p, Some(32))
            .map_err(|e| CoreError::new(CoreErrorKind::Crypto, e.to_string()))?,
    );
    let mut master = [0u8; 32];
    argon
        .hash_password_into(password.as_bytes(), salt, &mut master)
        .map_err(|e| CoreError::new(CoreErrorKind::Crypto, e.to_string()))?;
    let hk = Hkdf::<Sha256>::new(None, &master);
    let mut keys = PasswordKeys {
        auth_secret: [0; 32],
        backup_key: [0; 32],
    };
    hk.expand(b"koksha auth", &mut keys.auth_secret)
        .and_then(|()| hk.expand(b"koksha backup", &mut keys.backup_key))
        .map_err(|e| CoreError::new(CoreErrorKind::Crypto, e.to_string()))?;
    Ok(keys)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn light() -> KdfParams {
        KdfParams {
            m: 19456,
            t: 2,
            ..KdfParams::default()
        }
    }

    #[test]
    fn deterministic_and_distinct() {
        let a = derive_password_keys("pässword", &[1; 16], &light()).expect("kdf");
        let b = derive_password_keys("pässword", &[1; 16], &light()).expect("kdf");
        let c = derive_password_keys("pässword", &[2; 16], &light()).expect("kdf");
        assert_eq!(a.auth_secret, b.auth_secret);
        assert_ne!(a.auth_secret, a.backup_key);
        assert_ne!(a.auth_secret, c.auth_secret);
    }

    #[test]
    fn weak_params_rejected() {
        let weak = KdfParams {
            m: 1024,
            ..KdfParams::default()
        };
        assert_eq!(
            derive_password_keys("x", &[1; 16], &weak)
                .err()
                .expect("weak")
                .kind,
            CoreErrorKind::Crypto
        );
    }
}
