//! Encrypted copy of the identity key: XChaCha20-Poly1305 with `backup_key`.

use chacha20poly1305::aead::{Aead, KeyInit};
use chacha20poly1305::{XChaCha20Poly1305, XNonce};
use koksha_proto::auth::KeyBackup;
use koksha_proto::encoding::{b64_decode, b64_decode_exact, b64_encode};

use super::keys::random_bytes;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Encrypts the identity key secret (32 bytes) for storage on the server.
pub fn seal_identity(backup_key: &[u8; 32], identity_seed: &[u8; 32]) -> CoreResult<KeyBackup> {
    let nonce = random_bytes::<24>();
    let cipher = XChaCha20Poly1305::new(backup_key.into());
    let ct = cipher
        .encrypt(&XNonce::from(nonce), identity_seed.as_slice())
        .map_err(|_| CoreError::new(CoreErrorKind::Crypto, "encrypting the key copy"))?;
    Ok(KeyBackup {
        nonce: b64_encode(&nonce),
        ciphertext: b64_encode(&ct),
    })
}

/// Decrypts the copy. An error means a wrong password or a damaged copy.
pub fn open_identity(backup_key: &[u8; 32], backup: &KeyBackup) -> CoreResult<[u8; 32]> {
    let bad = || CoreError::new(CoreErrorKind::Crypto, "the key copy cannot be decrypted");
    let nonce = b64_decode_exact::<24>(&backup.nonce).map_err(|_| bad())?;
    let ct = b64_decode(&backup.ciphertext).map_err(|_| bad())?;
    let cipher = XChaCha20Poly1305::new(backup_key.into());
    let plain = cipher
        .decrypt(&XNonce::from(nonce), ct.as_slice())
        .map_err(|_| bad())?;
    plain.try_into().map_err(|_| bad())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip_and_wrong_key() {
        let seed = [7u8; 32];
        let b = seal_identity(&[1; 32], &seed).expect("seal");
        assert_eq!(open_identity(&[1; 32], &b).expect("open"), seed);
        assert!(open_identity(&[2; 32], &b).is_err());
    }
}
