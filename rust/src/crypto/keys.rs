//! Random values and Ed25519 signing keys.

use ed25519_dalek::SigningKey;
use koksha_proto::encoding::{b64_decode_exact, b64_encode, format_ed25519};

use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Random bytes from the system source.
pub fn random_bytes<const N: usize>() -> [u8; N] {
    let mut b = [0u8; N];
    getrandom::fill(&mut b).expect("the system source of random numbers is available");
    b
}

/// A random id for repeating requests (`txn_id`) and local entries.
pub fn random_id() -> String {
    b64_encode(&random_bytes::<12>())
}

/// A new device id: `DEV_` + 10 characters.
pub fn new_device_id() -> String {
    const ALPHABET: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    let suffix: String = random_bytes::<10>()
        .iter()
        .map(|b| ALPHABET[usize::from(*b) % ALPHABET.len()] as char)
        .collect();
    format!("DEV_{suffix}")
}

/// An Ed25519 secret key (of the identity or a device).
#[derive(Clone)]
pub struct SecretKey(SigningKey);

impl SecretKey {
    pub fn generate() -> Self {
        Self(SigningKey::from_bytes(&random_bytes::<32>()))
    }

    pub fn from_seed(seed: &[u8; 32]) -> Self {
        Self(SigningKey::from_bytes(seed))
    }

    /// From base64url (the form in which it is kept in device secrets).
    pub fn from_b64(s: &str) -> CoreResult<Self> {
        b64_decode_exact::<32>(s)
            .map(|seed| Self::from_seed(&seed))
            .map_err(|_| CoreError::new(CoreErrorKind::Crypto, "the secret key is damaged"))
    }

    pub fn seed(&self) -> [u8; 32] {
        self.0.to_bytes()
    }

    pub fn to_b64(&self) -> String {
        b64_encode(&self.seed())
    }

    /// The public key as `ed25519:…`.
    pub fn public(&self) -> String {
        format_ed25519(&self.0.verifying_key())
    }

    pub fn signing(&self) -> &SigningKey {
        &self.0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn device_id_shape() {
        let id = new_device_id();
        assert_eq!(id.len(), 14);
        assert!(id.starts_with("DEV_"));
    }

    #[test]
    fn seed_roundtrip() {
        let k = SecretKey::generate();
        let back = SecretKey::from_b64(&k.to_b64()).expect("b64");
        assert_eq!(back.public(), k.public());
    }
}
