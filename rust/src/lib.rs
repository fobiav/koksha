//! The core of the Koksha client.
//!
//! All client logic not related to drawing lives here, in Rust, and is the same on all platforms.
//! The interface (Flutter) sees only the module [`api`]: the bridge generates Dart wrappers for it.
//!
//! - [`api`]: functions and types available from Dart (a thin layer);
//! - [`net`]: the whole network: HTTP, WebSocket, SSH, parsing server errors;
//! - [`account`]: server discovery, sign-up, login, logout;
//! - [`journal`]: lines of the core for the journal of the app;
//! - [`crash`]: crashes of native code in the log;
//! - [`crypto`]: keys from the password, signing keys, the copy of the identity key;
//! - [`deploy`]: installation, update and backup of an own server over SSH;
//! - [`host`]: the server on this computer (the embedded `koksha-server`);
//! - [`record`]: recording a call to a file (picture and sound);
//! - [`input`]: remote control, foreign input into the shared screen;
//! - [`mic`]: threshold, gain and microphone test;
//! - [`overlay`]: participants' drawings over the shared screen;
//! - [`p2p`]: direct file transfer between devices (WebRTC);
//! - [`speech`]: the wave and the text of voice messages;
//! - [`spell`]: spelling with the system dictionary;
//! - [`web`]: a web page inside a window (YouTube clips);
//! - [`update`]: a newer version of the app is found, downloaded and installed;
//! - [`trials`]: hidden options of WebRTC;
//! - [`video`]: frames of clips and video stickers;
//! - [`voices`]: who is speaking in a call;
//! - [`error`]: the single error type of the core.

pub mod account;
pub mod api;
pub mod client;
pub mod clipboard;
mod crash;
pub mod crypto;
mod decoder;
pub mod deploy;
pub mod e2ee;
pub mod encoder;
pub mod error;
pub mod ext;
pub mod frame;
pub mod host;
pub mod input;
mod journal;
#[cfg(any(target_os = "android", target_os = "linux"))]
mod library;
// Bridge code, created by `flutter_rust_bridge_codegen generate`; do not edit by hand.
#[allow(clippy::all, clippy::unwrap_used, clippy::pedantic)]
mod frb_generated;
pub mod mic;
pub mod minimized;
pub mod net;
pub mod overlay;
pub mod p2p;
pub mod page;
#[cfg(windows)]
mod plugin;
mod power;
#[cfg(windows)]
mod programs;
pub mod protect;
#[cfg(target_os = "linux")]
mod pulse;
pub mod record;
mod screen;
mod sound;
pub mod speech;
pub mod spell;
#[cfg(windows)]
mod stereo;
pub mod store;
mod synth;
mod trials;
pub mod update;
pub mod video;
pub mod voices;
pub mod web;
