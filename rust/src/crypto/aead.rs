//! Symmetric encryption XChaCha20-Poly1305: `nonce (24) || ciphertext`. Encrypts the local
//! database, files and the backup of room keys.

use chacha20poly1305::aead::{Aead, KeyInit};
use chacha20poly1305::{XChaCha20Poly1305, XNonce};
use hkdf::Hkdf;
use sha2::Sha256;

use super::keys::random_bytes;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

const NONCE: usize = 24;

pub fn seal(key: &[u8; 32], plain: &[u8]) -> Vec<u8> {
    let nonce = random_bytes::<NONCE>();
    let ct = XChaCha20Poly1305::new(key.into())
        .encrypt(&XNonce::from(nonce), plain)
        .expect("XChaCha20-Poly1305 encrypts any data up to 256 GB");
    let mut out = Vec::with_capacity(NONCE + ct.len());
    out.extend_from_slice(&nonce);
    out.extend_from_slice(&ct);
    out
}

pub fn open(key: &[u8; 32], data: &[u8]) -> CoreResult<Vec<u8>> {
    let bad = || CoreError::new(CoreErrorKind::Crypto, "the data cannot be decrypted");
    if data.len() < NONCE {
        return Err(bad());
    }
    let (nonce, ct) = data.split_at(NONCE);
    let nonce: [u8; NONCE] = nonce.try_into().map_err(|_| bad())?;
    XChaCha20Poly1305::new(key.into())
        .decrypt(&XNonce::from(nonce), ct)
        .map_err(|_| bad())
}

/// A subkey for a separate purpose (HKDF-SHA256).
pub fn subkey(secret: &[u8; 32], info: &str) -> [u8; 32] {
    let mut out = [0u8; 32];
    Hkdf::<Sha256>::new(None, secret)
        .expand(info.as_bytes(), &mut out)
        .expect("32 bytes is a valid HKDF length");
    out
}

/// A random key (for files).
pub fn random_key() -> [u8; 32] {
    random_bytes::<32>()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip_and_tamper() {
        let k = [3u8; 32];
        let mut c = seal(&k, b"hello");
        assert_eq!(open(&k, &c).expect("open"), b"hello");
        c[30] ^= 1;
        assert!(open(&k, &c).is_err());
        assert!(open(&[4; 32], &seal(&k, b"x")).is_err());
        assert_ne!(subkey(&k, "a"), subkey(&k, "b"));
    }
}
