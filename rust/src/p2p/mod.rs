//! Direct file transfer between devices (spec 03 §3.11): a WebRTC connection without a server in
//! the middle, file pieces and the exchange format.
//!
//! - [`gather`]: own addresses, network interfaces and the external address through STUN;
//! - [`rtc`]: a connection with a data channel (the engine is `str0m`);
//! - [`wire`]: signals between devices and channel frames;
//! - [`pieces`]: a file in pieces, checking, writing.
//!
//! The module knows nothing about the account and rooms: `client/p2p.rs` decides who gives what to
//! whom.

mod gather;
pub mod pieces;
pub mod rtc;
pub mod wire;

use crate::error::{CoreError, CoreErrorKind};

pub(crate) fn failed(msg: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::P2p, msg.to_string())
}
