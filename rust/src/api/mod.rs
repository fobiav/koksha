//! Everything Dart sees. Only thin functions here: they call core modules and turn the result into
//! types for the interface. Do not put logic here.
//!
//! After a change: `flutter_rust_bridge_codegen generate`.

pub mod account;
pub mod app;
pub mod client;
pub mod clipboard;
pub mod deploy;
pub mod drawings_page;
pub mod extensions;
pub mod host;
pub mod input;
pub mod mic;
pub mod overlay;
pub mod record;
pub mod server;
pub mod speech;
pub mod spell;
pub mod synth;
pub mod update;
pub mod video;
pub mod voices;
pub mod web;
