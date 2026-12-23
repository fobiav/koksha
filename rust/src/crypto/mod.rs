//! Cryptography of the core: the only place where the client derives keys, creates signing keys and
//! encrypts the copy of the identity key (spec 01 §1.4). End-to-end encryption of messages
//! (vodozemac) is in the module `e2ee`.

pub mod aead;
mod backup;
mod kdf;
mod keys;
mod phrase;
mod verify;

pub use backup::{open_identity, seal_identity};
pub use kdf::{PasswordKeys, derive_password_keys};
pub use keys::{SecretKey, new_device_id, random_bytes, random_id};
pub use phrase::{PhraseKeys, account_data_key, new_phrase, phrase_keys, prefs_key};
pub use verify::emoji_code;
