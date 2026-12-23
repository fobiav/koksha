//! How keys are written in the protocol: `curve25519:<base64url>`, `ed25519:<base64url>`.

use koksha_proto::encoding::{b64_decode_exact, b64_encode};
use vodozemac::{Curve25519PublicKey, Ed25519PublicKey, KeyId};

use crate::error::{CoreError, CoreErrorKind, CoreResult};

const CURVE: &str = "curve25519:";
const ED: &str = "ed25519:";

pub fn curve_to_str(k: &Curve25519PublicKey) -> String {
    format!("{CURVE}{}", b64_encode(k.as_bytes()))
}

pub fn curve_from_str(s: &str) -> CoreResult<Curve25519PublicKey> {
    s.strip_prefix(CURVE)
        .and_then(|b| b64_decode_exact::<32>(b).ok())
        .map(Curve25519PublicKey::from_bytes)
        .ok_or_else(|| CoreError::new(CoreErrorKind::Crypto, format!("curve25519 key: {s}")))
}

pub fn ed_to_str(k: &Ed25519PublicKey) -> String {
    format!("{ED}{}", b64_encode(k.as_bytes()))
}

/// Id of a one-time key in characters the server allows.
pub fn key_id(id: &KeyId) -> String {
    id.to_base64().replace('+', "-").replace('/', "_")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn curve_roundtrip() {
        let acc = vodozemac::olm::Account::new();
        let k = acc.curve25519_key();
        let s = curve_to_str(&k);
        assert!(s.starts_with("curve25519:"));
        assert_eq!(curve_from_str(&s).expect("parse"), k);
        assert!(curve_from_str("curve25519:xx").is_err());
    }
}
