//! Servers on this computer (spec 10 of the server).

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::host;
pub use crate::host::{HostInfo, HostSettings};

/// A new invite code.
#[frb(sync)]
pub fn host_new_invite() -> String {
    host::new_invite()
}

/// Domain of a future server behind a relay (`pc-<key hash>.<relay domain>`).
pub async fn host_relay_domain(data_dir: String, relay: String) -> Result<String, CoreError> {
    host::relay_domain(&data_dir, &relay).await
}

/// Start a server (if already running, return its information).
pub async fn host_start(settings: HostSettings) -> Result<HostInfo, CoreError> {
    host::start(settings).await
}

/// A server is named by its data folder.
pub async fn host_stop(data_dir: String) {
    host::stop(&data_dir).await
}

/// Stop the server and delete everything it has.
pub async fn host_delete(data_dir: String) -> Result<(), CoreError> {
    host::delete(&data_dir).await
}

/// Information about a running server or `None`.
#[frb(sync)]
pub fn host_status(data_dir: String) -> Option<HostInfo> {
    host::status(&data_dir)
}
