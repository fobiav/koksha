//! Updating the app itself (a thin layer over [`crate::update`]).

use std::path::Path;

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::frb_generated::StreamSink;
use crate::update::{self, Release};

/// A newer version of the app.
#[frb(non_opaque)]
pub struct AppRelease {
    pub version: String,
    pub url: String,
    pub size: u64,
    pub sha256: String,
}

/// Progress of a download. The last event has `path` (the unpacked version) or `error`.
pub struct UpdateDownload {
    pub percent: u8,
    pub path: Option<String>,
    pub error: Option<CoreError>,
}

/// The version of this app.
#[frb(sync)]
pub fn app_version() -> String {
    update::CURRENT.to_owned()
}

/// Whether the app can update itself on this system.
#[frb(sync)]
pub fn update_supported() -> bool {
    update::PLATFORM.is_some()
}

/// Looks for a newer version on GitHub; `dir` is the folder for updates.
pub async fn update_check(dir: String) -> Result<Option<AppRelease>, CoreError> {
    Ok(update::check(Path::new(&dir)).await?.map(|r| AppRelease {
        version: r.version,
        url: r.url,
        size: r.size,
        sha256: r.sha256,
    }))
}

/// Downloads and unpacks a version into `dir` (a folder only for updates).
pub async fn update_download(release: AppRelease, dir: String, sink: StreamSink<UpdateDownload>) {
    let release = Release {
        version: release.version,
        url: release.url,
        size: release.size,
        sha256: release.sha256,
    };
    let event = |percent| UpdateDownload {
        percent,
        path: None,
        error: None,
    };
    let last = std::sync::atomic::AtomicU8::new(u8::MAX);
    let result = update::fetch(&release, Path::new(&dir), |p| {
        if last.swap(p, std::sync::atomic::Ordering::Relaxed) != p {
            let _ = sink.add(event(p));
        }
    })
    .await;
    let _ = sink.add(match result {
        Ok(path) => UpdateDownload {
            path: Some(path.to_string_lossy().into_owned()),
            ..event(100)
        },
        Err(e) => UpdateDownload {
            error: Some(e),
            ..event(0)
        },
    });
}

/// Starts putting the unpacked version in place of this one. After that the app must exit.
pub fn update_install(path: String) -> Result<(), CoreError> {
    update::install(Path::new(&path))
}

/// The app is closing: end it if it has not closed in `ms`.
#[frb(sync)]
pub fn exit_within(ms: u32) {
    update::exit_within(std::time::Duration::from_millis(ms.into()));
}
