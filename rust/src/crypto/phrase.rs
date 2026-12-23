//! Recovery phrase (spec 09 §9.1) and the key of the account data copy (§9.2).

use hkdf::Hkdf;
use sha2::Sha256;

use super::keys::random_bytes;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Values from the phrase: `auth` goes to the server, `key` encrypts the copy of the identity key.
pub struct PhraseKeys {
    pub auth: [u8; 32],
    pub key: [u8; 32],
}

fn hkdf(secret: &[u8], salt: &[u8], info: &[u8]) -> [u8; 32] {
    let mut out = [0u8; 32];
    Hkdf::<Sha256>::new(Some(salt), secret)
        .expand(info, &mut out)
        .expect("32 bytes is a valid HKDF-SHA256 length");
    out
}

/// A new phrase of 12 English words (128 bits of randomness).
pub fn new_phrase() -> String {
    bip39::Mnemonic::from_entropy(&random_bytes::<16>())
        .expect("16 bytes is a valid length for BIP-39")
        .to_string()
}

/// Keys from the phrase. Case and extra spaces do not matter; a wrong word or checksum is the error
/// `crypto`.
pub fn phrase_keys(phrase: &str) -> CoreResult<PhraseKeys> {
    let normalized = phrase
        .split_whitespace()
        .map(str::to_lowercase)
        .collect::<Vec<_>>()
        .join(" ");
    let m = bip39::Mnemonic::parse_in_normalized(bip39::Language::English, &normalized)
        .map_err(|e| CoreError::new(CoreErrorKind::Crypto, format!("phrase: {e}")))?;
    let entropy = m.to_entropy();
    if entropy.len() != 16 {
        return Err(CoreError::new(
            CoreErrorKind::Crypto,
            "phrase: 12 words are needed",
        ));
    }
    Ok(PhraseKeys {
        auth: hkdf(&entropy, b"koksha recovery", b"auth"),
        key: hkdf(&entropy, b"koksha recovery", b"key"),
    })
}

/// The key of the account data copy, from the identity key.
pub fn account_data_key(identity_seed: &[u8; 32]) -> [u8; 32] {
    hkdf(identity_seed, b"koksha account backup", b"data")
}

/// The key of client settings in `prefs.enc` (spec 03 §3.1.1).
pub fn prefs_key(identity_seed: &[u8; 32]) -> [u8; 32] {
    hkdf(identity_seed, b"koksha prefs", b"enc")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn phrase_roundtrip_and_normalization() {
        let p = new_phrase();
        assert_eq!(p.split(' ').count(), 12);
        let a = phrase_keys(&p).expect("keys");
        let b =
            phrase_keys(&format!("  {}  ", p.to_uppercase().replace(' ', "   "))).expect("keys");
        assert_eq!(a.auth, b.auth);
        assert_ne!(a.auth, a.key);
    }

    #[test]
    fn bad_phrase_is_rejected() {
        assert!(phrase_keys("abandon abandon abandon").is_err());
        let mut words: Vec<String> = new_phrase().split(' ').map(str::to_owned).collect();
        words[0] = "notaword".into();
        assert!(phrase_keys(&words.join(" ")).is_err());
    }
}
