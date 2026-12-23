//! The server on this computer (spec 10 of the server).

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::host;
pub use crate::host::{HostInfo, HostSettings};

/// Default port.
#[frb(sync)]
pub fn host_default_port() -> u16 {
    host::DEFAULT_PORT
}

/// A new invite code.
#[frb(sync)]
pub fn host_new_invite() -> String {
    host::new_invite()
}

/// Domain of a future server behind a relay (`pc-<key hash>.<relay domain>`).
pub async fn host_relay_domain(data_dir: String, relay: String) -> Result<String, CoreError> {
    host::relay_domain(&data_dir, &relay).await
}

/// Start the server (if already running, return its information).
pub async fn host_start(settings: HostSettings) -> Result<HostInfo, CoreError> {
    host::start(settings).await
}

pub async fn host_stop() {
    host::stop().await
}

/// Information about the running server or `None`.
#[frb(sync)]
pub fn host_status() -> Option<HostInfo> {
    host::status()
}
