//! Extensions: small programs of the user community that change the look and behaviour of the app.
//!
//! An extension runs in a closed engine ([`vm`]) in its own thread ([`worker`]) and reaches the app
//! only through [`door`], which checks every request against what the person has allowed. Permissions
//! are given, and extensions are installed, only by the functions of [`Extensions`]; the interface
//! calls them after a press, and the door has no request that leads here.

mod door;
pub mod manifest;
mod net;
mod registry;
mod vm;
mod worker;

use std::sync::Arc;

pub use registry::{Extensions, Item, Known, Origin, Publisher};

/// Something an extension has shown or changed, or `changed`: the list has to be read again.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Update {
    pub extension: String,
    /// The chat of the copy that speaks; `None`: the app one.
    pub room_id: Option<String>,
    /// `look`, `effect`, `feel`, `voice`, `control`, `window`, `toast`, `note`, `draft`, `stopped`, `changed`.
    pub kind: String,
    pub json: String,
}

pub type Tell = Arc<dyn Fn(Update) + Send + Sync>;

/// A line of the journal: what the extension did.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Entry {
    pub ts: i64,
    /// `log`, `error`, `fetch`, `send`, `react`.
    pub kind: String,
    pub text: String,
}

/// A message as extensions may see it.
#[derive(Debug, Clone, Default)]
pub struct Fresh {
    pub id: String,
    pub room_id: String,
    pub sender: String,
    pub sender_name: String,
    pub text: String,
    pub mine: bool,
    pub ts: i64,
    /// Names of the attached files.
    pub files: Vec<String>,
    /// The emoji of a sticker.
    pub sticker: Option<String>,
    /// It came while the app was closed or without a connection.
    pub missed: bool,
}

/// What an extension can reach in the chats of the account, one chat at a time.
pub trait Chats: Send + Sync {
    /// `dm`, `group`, `channel`, `saved`.
    fn kind(&self, room: &str) -> &'static str;
    fn title(&self, room: &str) -> String;
    /// Adds a reaction if it is not there yet. The message must be of this room.
    fn react(&self, room: &str, message: &str, emoji: &str) -> Result<(), String>;
    /// `extension`: its name, the message carries it.
    fn send(
        &self,
        room: &str,
        text: &str,
        reply: Option<String>,
        extension: &str,
    ) -> Result<(), String>;
    /// What the copy of a chat keeps (encrypted in the database of the account).
    fn load(&self, extension: &str, room: &str) -> Option<Vec<u8>>;
    fn save(&self, extension: &str, room: &str, bytes: &[u8]) -> Result<(), String>;
    fn forget(&self, extension: &str);
}
