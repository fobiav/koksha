//! The single error type of the core. Comes to Dart as the exception `CoreError`. The bridge reads
//! this module directly (see `flutter_rust_bridge.yaml`).

use flutter_rust_bridge::frb;
pub use koksha_proto::ErrorCode;

// Protocol error codes get to Dart as they are.
#[frb(mirror(ErrorCode))]
pub enum _ErrorCode {
    BadRequest,
    Unauthorized,
    Forbidden,
    NotFound,
    Conflict,
    RateLimited,
    Internal,
    Unavailable,
    Gone,
}

/// What went wrong. The interface picks the text for the person by the kind of error.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CoreErrorKind {
    /// The server address is written wrongly.
    InvalidUrl,
    /// The server did not answer (no network, wrong address, timeout).
    Network,
    /// Something other than a Koksha server answers at the address.
    NotKoksha,
    /// The server returned a protocol error, its code is in `api_code`.
    Api,
    /// A wrong user address (`name@domain`) or name.
    InvalidAddress,
    /// The password does not match the key copy or the key is damaged.
    Crypto,
    /// Sign-up is closed on the server.
    RegistrationClosed,
    /// No server from the list responds.
    NoServer,
    /// The protocol version of the server does not match the client's.
    Incompatible,
    /// The local database on the device is unavailable or damaged.
    Storage,
    /// A file on the device cannot be read or written.
    Io,
    /// SSH: the login, password or key did not work.
    SshAuth,
    /// SSH: the server key does not match the remembered one (the server was reinstalled or
    /// substituted).
    HostKeyChanged,
    /// Server installation stopped with an error, its text is in `message`.
    Install,
    /// The server on this computer did not start (wrong settings, a damaged database).
    Host,
    /// Another program or the system holds the port, its number is in `message`.
    PortTaken,
    /// The given server does not work as a relay.
    NotRelay,
    /// Call recording did not start or was not finished.
    Record,
    /// Direct file transfer failed, details are in `message`.
    P2p,
    /// An extension cannot be installed or run, details are in `message`.
    Extension,
}

#[frb(non_opaque)]
#[derive(Debug, Clone, thiserror::Error)]
#[error("{kind:?}: {message}")]
pub struct CoreError {
    pub kind: CoreErrorKind,
    /// The server's error code if `kind == Api`.
    pub api_code: Option<ErrorCode>,
    /// Details for the log (not to be shown to the person).
    pub message: String,
    /// The new address if the account has moved (`api_code == Gone`).
    pub moved_to: Option<String>,
}

impl CoreError {
    pub fn new(kind: CoreErrorKind, message: impl Into<String>) -> Self {
        Self {
            kind,
            api_code: None,
            message: message.into(),
            moved_to: None,
        }
    }

    pub fn api(code: ErrorCode, message: impl Into<String>) -> Self {
        Self {
            kind: CoreErrorKind::Api,
            api_code: Some(code),
            message: message.into(),
            moved_to: None,
        }
    }
}

pub type CoreResult<T> = Result<T, CoreError>;

impl From<rusqlite::Error> for CoreError {
    fn from(e: rusqlite::Error) -> Self {
        CoreError::new(CoreErrorKind::Storage, e.to_string())
    }
}
