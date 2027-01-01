//! Updating the app itself: a newer release on GitHub is found, downloaded, checked and put in place
//! of the running one.
//!
//! A release has the file `latest.json` ([`Manifest`]) with the size and SHA-256 of every archive.
//! The new version is unpacked next to the app data. To install it, its own executable is started
//! with [`APPLY_ARG`]: it waits until the old app exits, swaps the files and starts the app again.
//! If the swap fails, the old files come back.
//!
//! On Android the downloaded package goes to the system installer, which asks the person.

use std::collections::BTreeMap;
use std::ffi::OsString;
use std::fs;
use std::io::{self, Write as _};
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::{Duration, Instant};

use serde::Deserialize;
use sha2::{Digest, Sha256};
use url::Url;

use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::Http;

/// The version of this app.
pub const CURRENT: &str = env!("CARGO_PKG_VERSION");
/// The switch the new version is started with to put itself in place of the old one.
pub const APPLY_ARG: &str = "--apply-update";

const RELEASES: &str = "https://github.com/fobiav/koksha/releases";
/// Another address of releases, to try an update out.
const RELEASES_ENV: &str = "KOKSHA_UPDATE_URL";
/// Written into an unpacked version when it is complete.
const READY: &str = ".koksha-ready";
/// The old files while the new ones are being put in place.
const OLD: &str = ".koksha-old";
const EXE: &str = if cfg!(windows) {
    "koksha.exe"
} else if cfg!(target_os = "android") {
    "koksha.apk"
} else {
    "koksha"
};
/// The old app says goodbye to a call and closes in a second or two. If it takes longer, it hangs and
/// is ended.
const EXIT_WAIT: Duration = Duration::from_secs(15);
/// An ended process is gone at once.
const KILL_WAIT: Duration = Duration::from_secs(5);
/// An antivirus can hold a file for a moment.
const FILE_WAIT: Duration = Duration::from_secs(10);

/// Name of this platform in the manifest; `None`: the app cannot update itself here.
pub const PLATFORM: Option<&str> = if cfg!(all(windows, target_arch = "x86_64")) {
    Some("windows-x64")
} else if cfg!(all(target_os = "linux", target_arch = "x86_64")) {
    Some("linux-x64")
} else if cfg!(all(target_os = "android", target_arch = "aarch64")) {
    Some("android-arm64-v8a")
} else if cfg!(all(target_os = "android", target_arch = "arm")) {
    Some("android-armeabi-v7a")
} else if cfg!(all(target_os = "android", target_arch = "x86_64")) {
    Some("android-x86_64")
} else {
    None
};

#[derive(Debug, Deserialize)]
struct Manifest {
    version: String,
    files: BTreeMap<String, ManifestFile>,
}

#[derive(Debug, Clone, Deserialize)]
struct ManifestFile {
    name: String,
    size: u64,
    sha256: String,
}

/// A newer version.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Release {
    pub version: String,
    pub url: String,
    pub size: u64,
    pub sha256: String,
}

fn io_error(e: impl std::fmt::Display) -> CoreError {
    CoreError::new(CoreErrorKind::Io, e.to_string())
}

fn bad(message: impl Into<String>) -> CoreError {
    CoreError::new(CoreErrorKind::NotKoksha, message)
}

/// `1.2.3` as numbers; anything else is not a version.
fn parse_version(v: &str) -> Option<[u32; 3]> {
    let mut parts = v.split('.').map(|p| p.parse().ok());
    let out = [parts.next()??, parts.next()??, parts.next()??];
    parts.next().is_none().then_some(out)
}

/// The release of a manifest, if it is newer than `current` and has a file for `platform`.
fn newer(m: &Manifest, base: &str, platform: &str, current: &str) -> CoreResult<Option<Release>> {
    let version = parse_version(&m.version).ok_or_else(|| bad("latest.json: version"))?;
    if parse_version(current).is_none_or(|c| version <= c) {
        return Ok(None);
    }
    let Some(f) = m.files.get(platform) else {
        return Ok(None);
    };
    let plain = |c: char| c.is_ascii_alphanumeric() || "._-".contains(c);
    if !f.name.chars().all(plain) || f.sha256.len() != 64 {
        return Err(bad("latest.json: file"));
    }
    let [a, b, c] = version;
    Ok(Some(Release {
        version: format!("{a}.{b}.{c}"),
        url: format!("{base}/download/v{a}.{b}.{c}/{}", f.name),
        size: f.size,
        sha256: f.sha256.to_ascii_lowercase(),
    }))
}

/// Looks for a newer version. When there is none, what is left of the last update in `dir` is deleted.
pub async fn check(dir: &Path) -> CoreResult<Option<Release>> {
    let Some(platform) = PLATFORM else {
        return Ok(None);
    };
    let base = std::env::var(RELEASES_ENV).unwrap_or_else(|_| RELEASES.to_owned());
    let found = check_at(base.trim_end_matches('/'), platform, CURRENT).await?;
    if found.is_none() {
        let _ = fs::remove_dir_all(dir);
    }
    Ok(found)
}

async fn check_at(base: &str, platform: &str, current: &str) -> CoreResult<Option<Release>> {
    let url = Url::parse(&format!("{base}/latest/download/latest.json")).map_err(io_error)?;
    let manifest: Manifest = Http::shared().get_json(url, None).await?;
    newer(&manifest, base, platform, current)
}

/// Downloads a release and unpacks it into a folder inside `dir`, which holds only updates. What was
/// unpacked before is not downloaded again; other versions are deleted.
pub async fn fetch(r: &Release, dir: &Path, progress: impl Fn(u8)) -> CoreResult<PathBuf> {
    let dest = dir.join(&r.version);
    if fs::read_to_string(dest.join(READY)).is_ok_and(|s| s == r.sha256) {
        return Ok(dest);
    }
    fs::create_dir_all(dir).map_err(io_error)?;
    for e in fs::read_dir(dir).map_err(io_error)?.flatten() {
        // A folder can be busy for a moment after an update: it goes away next time.
        let _ = if e.path().is_dir() {
            fs::remove_dir_all(e.path())
        } else {
            fs::remove_file(e.path())
        };
    }
    let archive = dir.join("download");
    let url = Url::parse(&r.url).map_err(io_error)?;
    Http::shared()
        .save(url, &archive, r.size, |done| {
            progress(u8::try_from(done * 100 / r.size.max(1)).unwrap_or(100));
        })
        .await?;
    let (from, to, sha) = (archive.clone(), dest.clone(), r.sha256.clone());
    let unpacked = tokio::task::spawn_blocking(move || {
        if file_hash(&from).map_err(io_error)? != sha {
            return Err(bad("the downloaded update is damaged"));
        }
        unpack(&from, &to).map_err(io_error)?;
        if !to.join(EXE).is_file() {
            return Err(bad("there is no app in the update"));
        }
        fs::write(to.join(READY), sha).map_err(io_error)
    })
    .await
    .map_err(io_error)?;
    let _ = fs::remove_file(&archive);
    unpacked.map(|()| dest)
}

fn file_hash(path: &Path) -> io::Result<String> {
    let mut hasher = Sha256::new();
    io::copy(&mut fs::File::open(path)?, &mut HashWriter(&mut hasher))?;
    Ok(hasher
        .finalize()
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect())
}

struct HashWriter<'a>(&'a mut Sha256);

impl io::Write for HashWriter<'_> {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        self.0.update(buf);
        Ok(buf.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        Ok(())
    }
}

/// Windows archives are ZIP with the files at the top.
#[cfg(windows)]
fn unpack(archive: &Path, to: &Path) -> io::Result<()> {
    zip::ZipArchive::new(fs::File::open(archive)?)?
        .extract(to)
        .map_err(io::Error::other)
}

/// Linux archives are `tar.gz` with the files in one folder.
#[cfg(target_os = "linux")]
fn unpack(archive: &Path, to: &Path) -> io::Result<()> {
    let gz = flate2::read::GzDecoder::new(io::BufReader::new(fs::File::open(archive)?));
    let mut tar = tar::Archive::new(gz);
    fs::create_dir_all(to)?;
    for entry in tar.entries()? {
        let mut entry = entry?;
        let path = entry.path()?.into_owned();
        let inner: PathBuf = path.components().skip(1).collect();
        if inner.as_os_str().is_empty() {
            continue;
        }
        if inner
            .components()
            .any(|c| !matches!(c, std::path::Component::Normal(_)))
        {
            return Err(io::Error::other("a path outside the app"));
        }
        if let Some(parent) = inner.parent() {
            fs::create_dir_all(to.join(parent))?;
        }
        entry.unpack(to.join(inner))?;
    }
    Ok(())
}

/// The system installer takes the package as it is.
#[cfg(target_os = "android")]
fn unpack(archive: &Path, to: &Path) -> io::Result<()> {
    fs::create_dir_all(to)?;
    fs::rename(archive, to.join(EXE))
}

#[cfg(not(any(windows, target_os = "linux", target_os = "android")))]
fn unpack(_: &Path, _: &Path) -> io::Result<()> {
    Err(io::ErrorKind::Unsupported.into())
}

/// Starts the installation of an unpacked version; after that the app must exit.
pub fn install(unpacked: &Path) -> CoreResult<()> {
    let app = std::env::current_exe().map_err(io_error)?;
    let folder = app
        .parent()
        .ok_or_else(|| io_error("no folder of the app"))?;
    // Better to find out now than after the app has closed.
    let probe = folder.join(".koksha-probe");
    fs::write(&probe, b"").map_err(io_error)?;
    let _ = fs::remove_file(&probe);
    let mut run = Command::new(unpacked.join(EXE));
    run.current_dir(unpacked)
        .arg(APPLY_ARG)
        .arg(folder)
        .arg(std::process::id().to_string());
    run.spawn().map(|_| ()).map_err(io_error)
}

/// What the new version does when started with [`APPLY_ARG`]: `<folder of the app> <process to wait
/// for>`. Returns the exit code.
pub fn apply(args: impl Iterator<Item = OsString>) -> i32 {
    let args: Vec<OsString> = args.collect();
    let [folder, pid] = args.as_slice() else {
        return 2;
    };
    let folder = PathBuf::from(folder);
    let Some(from) = std::env::current_exe()
        .ok()
        .and_then(|p| p.parent().map(Path::to_owned))
    else {
        return 2;
    };
    let mut killed = false;
    let exited = pid.to_str().and_then(|p| p.parse().ok()).is_some_and(|p| {
        wait_exit(p, EXIT_WAIT) || {
            killed = end_process(p, &folder.join(EXE));
            wait_exit(p, KILL_WAIT)
        }
    });
    let swapped = if exited {
        swap(&from, &folder)
    } else {
        Err(io::Error::other("the old app did not exit"))
    };
    // Unpacked into `<data folder>/update/<version>`, the log of the app is in the data folder.
    if let Some(log) = from.ancestors().nth(2).map(|d| d.join("koksha.log")) {
        let result = match &swapped {
            Ok(()) => "installed".to_owned(),
            Err(e) => format!("not installed: {e}"),
        };
        let hung = if killed {
            " (the old app hung and was ended)"
        } else {
            ""
        };
        let _ = fs::OpenOptions::new()
            .append(true)
            .open(log)
            .and_then(|mut f| writeln!(f, "{}  Update: {CURRENT} {result}{hung}", local_time()));
    }
    if swapped.is_ok() {
        note_version();
        renew_icons();
    }
    // Whatever happened, the person gets their app back.
    let started = Command::new(folder.join(EXE)).current_dir(&folder).spawn();
    i32::from(swapped.is_err() || started.is_err())
}

/// Windows keeps the pictures of shortcuts and goes on showing the old icon until it is told.
fn renew_icons() {
    #[cfg(windows)]
    {
        use windows::Win32::UI::Shell::{SHCNE_ASSOCCHANGED, SHCNF_FLUSHNOWAIT, SHChangeNotify};
        // SAFETY: only a notice, without anything of ours in it.
        unsafe { SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_FLUSHNOWAIT, None, None) };
    }
}

/// `2026-01-31T12:00:00.000`, like in the log of the app.
#[cfg(windows)]
pub(crate) fn local_time() -> String {
    // SAFETY: only returns the time.
    let t = unsafe { windows::Win32::System::SystemInformation::GetLocalTime() };
    format!(
        "{:04}-{:02}-{:02}T{:02}:{:02}:{:02}.{:03}",
        t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, t.wMilliseconds
    )
}

#[cfg(not(windows))]
pub(crate) fn local_time() -> String {
    let out = Command::new("date").arg("+%FT%T.%3N").output();
    out.map(|o| String::from_utf8_lossy(&o.stdout).trim().to_owned())
        .unwrap_or_default()
}

/// The list of installed apps shows the new version, if the app came from the installer
/// (`windows/installer`).
#[cfg(windows)]
fn note_version() {
    use std::os::windows::process::CommandExt;
    const KEY: &str = r"HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\space.koksha";
    const CREATE_NO_WINDOW: u32 = 0x0800_0000;
    let reg = |args: &[&str]| {
        Command::new("reg")
            .args(args)
            .creation_flags(CREATE_NO_WINDOW)
            .status()
            .is_ok_and(|s| s.success())
    };
    if reg(&["query", KEY]) {
        reg(&["add", KEY, "/v", "DisplayVersion", "/d", CURRENT, "/f"]);
    }
}

#[cfg(not(windows))]
fn note_version() {}

/// All files of a folder with paths relative to it.
fn files_of(root: &Path) -> io::Result<Vec<PathBuf>> {
    let mut out = Vec::new();
    let mut stack = vec![PathBuf::new()];
    while let Some(dir) = stack.pop() {
        for e in fs::read_dir(root.join(&dir))? {
            let e = e?;
            let path = dir.join(e.file_name());
            if e.file_type()?.is_dir() {
                stack.push(path);
            } else if path != Path::new(READY) {
                out.push(path);
            }
        }
    }
    Ok(out)
}

fn patiently<T>(mut f: impl FnMut() -> io::Result<T>) -> io::Result<T> {
    let start = Instant::now();
    loop {
        match f() {
            Err(e) if e.kind() != io::ErrorKind::NotFound && start.elapsed() < FILE_WAIT => {
                std::thread::sleep(Duration::from_millis(200));
            }
            done => return done,
        }
    }
}

/// Puts the files of `from` into `to`. On an error everything returns to its place.
fn swap(from: &Path, to: &Path) -> io::Result<()> {
    let old = to.join(OLD);
    if old.exists() {
        // The previous attempt was cut off: first back to how it was.
        restore(&old, to)?;
    }
    let files = files_of(from)?;
    let result = files.iter().try_for_each(|f| {
        let (target, kept) = (to.join(f), old.join(f));
        for parent in [target.parent(), kept.parent()].into_iter().flatten() {
            fs::create_dir_all(parent)?;
        }
        if target.exists() {
            patiently(|| fs::rename(&target, &kept))?;
        }
        patiently(|| fs::copy(from.join(f), &target)).map(|_| ())
    });
    match result {
        Ok(()) => {
            let _ = fs::remove_dir_all(&old);
            Ok(())
        }
        Err(e) => {
            restore(&old, to)?;
            Err(e)
        }
    }
}

fn restore(old: &Path, to: &Path) -> io::Result<()> {
    if !old.exists() {
        return Ok(());
    }
    for f in files_of(old)? {
        patiently(|| {
            let _ = fs::remove_file(to.join(&f));
            fs::rename(old.join(&f), to.join(&f))
        })?;
    }
    fs::remove_dir_all(old)
}

#[cfg(windows)]
#[allow(unsafe_code)]
fn wait_exit(pid: u32, limit: Duration) -> bool {
    use windows::Win32::Foundation::{CloseHandle, WAIT_OBJECT_0};
    use windows::Win32::System::Threading::{
        OpenProcess, PROCESS_SYNCHRONIZE, WaitForSingleObject,
    };
    // SAFETY: the handle comes from OpenProcess and is closed once.
    unsafe {
        let Ok(process) = OpenProcess(PROCESS_SYNCHRONIZE, false, pid) else {
            // There is no such process any more.
            return true;
        };
        let ms = u32::try_from(limit.as_millis()).unwrap_or(u32::MAX);
        let done = WaitForSingleObject(process, ms) == WAIT_OBJECT_0;
        let _ = CloseHandle(process);
        done
    }
}

#[cfg(not(windows))]
fn wait_exit(pid: u32, limit: Duration) -> bool {
    let start = Instant::now();
    // A zombie has already exited: its parent just has not asked about it.
    let alive = || {
        fs::read_to_string(format!("/proc/{pid}/stat"))
            .is_ok_and(|s| !s.rsplit(')').next().unwrap_or("").starts_with(" Z"))
    };
    while alive() {
        if start.elapsed() > limit {
            return false;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    true
}

/// Ends the process if it still is the app at this path: the number could have gone to another one.
#[cfg(windows)]
fn end_process(pid: u32, app: &Path) -> bool {
    use windows::Win32::Foundation::{CloseHandle, MAX_PATH};
    use windows::Win32::System::Threading::{
        OpenProcess, PROCESS_NAME_WIN32, PROCESS_QUERY_LIMITED_INFORMATION, PROCESS_TERMINATE,
        QueryFullProcessImageNameW, TerminateProcess,
    };
    use windows::core::PWSTR;
    let access = PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_TERMINATE;
    let mut name = vec![0u16; 4 * MAX_PATH as usize];
    let mut len = name.len() as u32;
    // SAFETY: the handle comes from OpenProcess and is closed once; the buffer is ours and its length
    // is passed.
    unsafe {
        let Ok(process) = OpenProcess(access, false, pid) else {
            return false;
        };
        let known = QueryFullProcessImageNameW(
            process,
            PROCESS_NAME_WIN32,
            PWSTR(name.as_mut_ptr()),
            &mut len,
        )
        .is_ok();
        let path = PathBuf::from(String::from_utf16_lossy(&name[..len as usize]));
        let same =
            known && matches!((path.canonicalize(), app.canonicalize()), (Ok(a), Ok(b)) if a == b);
        let ended = same && TerminateProcess(process, 0).is_ok();
        let _ = CloseHandle(process);
        ended
    }
}

#[cfg(not(windows))]
fn end_process(pid: u32, app: &Path) -> bool {
    let same = fs::read_link(format!("/proc/{pid}/exe")).is_ok_and(|p| p == app);
    same && Command::new("kill")
        .args(["-9", &pid.to_string()])
        .status()
        .is_ok_and(|s| s.success())
}

/// Time to write down where a closing app hangs before it is ended.
const REPORT: Duration = Duration::from_millis(500);

/// Called from the thread that closes the app: if it has not in this time, it hangs (a driver or a
/// library does not let go) and is ended. A hung app cannot be started again or updated. Everything
/// is saved by now.
pub fn exit_within(limit: Duration) {
    let closing = crate::crash::thread_id();
    std::thread::spawn(move || {
        std::thread::sleep(limit.saturating_sub(REPORT));
        crate::crash::report_hang(closing);
    });
    std::thread::spawn(move || {
        std::thread::sleep(limit);
        end_self();
    });
}

/// At once, without the clean-up of libraries: it is what hangs.
#[cfg(windows)]
fn end_self() {
    use windows::Win32::System::Threading::{GetCurrentProcess, TerminateProcess};
    // SAFETY: ends this very process.
    unsafe {
        let _ = TerminateProcess(GetCurrentProcess(), 0);
    }
}

#[cfg(not(windows))]
fn end_self() {
    std::process::abort();
}

/// Called by the launcher (`windows/runner`, `linux/runner`) before the interface starts.
#[unsafe(no_mangle)]
pub extern "C" fn koksha_apply_update() -> i32 {
    apply(std::env::args_os().skip(2))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn manifest(version: &str, name: &str) -> Manifest {
        serde_json::from_value(serde_json::json!({
            "version": version,
            "files": {"linux-x64": {"name": name, "size": 5, "sha256": "A".repeat(64)}},
        }))
        .expect("manifest")
    }

    fn temp(name: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("koksha-up-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).expect("dir");
        dir
    }

    #[test]
    fn only_a_newer_version_with_a_file_for_the_platform() {
        let find = |v: &str, platform: &str| {
            newer(&manifest(v, "k.tar.gz"), "https://x/r", platform, "0.9.10")
        };
        assert_eq!(find("0.9.10", "linux-x64").expect("same"), None);
        assert_eq!(find("0.9.9", "linux-x64").expect("older"), None);
        assert_eq!(find("1.0.0", "windows-x64").expect("no file"), None);
        let r = find("0.10.0", "linux-x64").expect("ok").expect("newer");
        assert_eq!(r.url, "https://x/r/download/v0.10.0/k.tar.gz");
        assert_eq!(r.sha256, "a".repeat(64));
        assert!(find("1.0/../x", "linux-x64").is_err());
        let evil = manifest("1.0.0", "../evil");
        assert!(newer(&evil, "https://x", "linux-x64", "0.1.0").is_err());
    }

    #[test]
    fn swaps_files_and_keeps_foreign_ones() {
        let dir = temp("swap");
        let (from, to) = (dir.join("new"), dir.join("app"));
        for (path, text) in [
            (from.join(EXE), "new"),
            (from.join("data/a"), "new a"),
            (from.join(READY), "x"),
            (to.join(EXE), "old"),
            (to.join("mine.txt"), "mine"),
        ] {
            fs::create_dir_all(path.parent().expect("parent")).expect("dir");
            fs::write(path, text).expect("write");
        }
        swap(&from, &to).expect("swap");
        let read = |p: &str| fs::read_to_string(to.join(p)).expect("read");
        assert_eq!(read(EXE), "new");
        assert_eq!(read("data/a"), "new a");
        assert_eq!(read("mine.txt"), "mine");
        assert!(!to.join(READY).exists());
        assert!(!to.join(OLD).exists());
        let _ = fs::remove_dir_all(dir);
    }

    #[test]
    fn a_failed_swap_returns_everything() {
        let dir = temp("fail");
        let (from, to) = (dir.join("new"), dir.join("app"));
        fs::create_dir_all(from.join("z")).expect("dir");
        fs::create_dir_all(&to).expect("dir");
        fs::write(from.join(EXE), "new").expect("write");
        fs::write(from.join("z/lib"), "new").expect("write");
        fs::write(to.join(EXE), "old").expect("write");
        // A file is in the way of a folder: `z/lib` cannot be written.
        fs::write(to.join("z"), "file").expect("write");
        assert!(swap(&from, &to).is_err());
        assert_eq!(fs::read_to_string(to.join(EXE)).expect("read"), "old");
        assert!(!to.join(OLD).exists());
        let _ = fs::remove_dir_all(dir);
    }

    #[cfg(target_os = "linux")]
    #[tokio::test]
    async fn downloads_checks_and_unpacks() {
        use axum::extract::Path as P;
        let dir = temp("fetch");
        let mut gz = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::fast());
        {
            let mut t = tar::Builder::new(&mut gz);
            let mut h = tar::Header::new_gnu();
            h.set_size(3);
            h.set_mode(0o755);
            t.append_data(&mut h, "koksha/koksha", &b"app"[..])
                .expect("tar");
            t.finish().expect("tar");
        }
        let bytes = gz.finish().expect("gz");
        let sha: String = Sha256::digest(&bytes)
            .iter()
            .map(|b| format!("{b:02x}"))
            .collect();
        let json = serde_json::json!({"version": "9.0.0", "files": {"linux-x64":
            {"name": "k.tar.gz", "size": bytes.len(), "sha256": sha}}});
        let app = axum::Router::new()
            .route(
                "/latest/download/latest.json",
                axum::routing::get(move || async move { axum::Json(json) }),
            )
            .route(
                "/download/{v}/{name}",
                axum::routing::get(move |P((v, _)): P<(String, String)>| async move {
                    assert_eq!(v, "v9.0.0");
                    bytes
                }),
            );
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("bind");
        let base = format!("http://{}", listener.local_addr().expect("addr"));
        let server = tokio::spawn(async move { axum::serve(listener, app).await });

        let r = check_at(&base, "linux-x64", "0.1.0")
            .await
            .expect("check")
            .expect("newer");
        let mut wrong = r.clone();
        wrong.sha256 = "0".repeat(64);
        assert!(fetch(&wrong, &dir, |_| ()).await.is_err());
        let last = std::sync::atomic::AtomicU8::new(0);
        let done = fetch(&r, &dir, |p| {
            last.store(p, std::sync::atomic::Ordering::Relaxed)
        })
        .await
        .expect("fetch");
        assert_eq!(last.into_inner(), 100);
        assert_eq!(fs::read_to_string(done.join(EXE)).expect("exe"), "app");
        server.abort();
        // The second time nothing is downloaded.
        assert_eq!(fetch(&r, &dir, |_| ()).await.expect("again"), done);
        let _ = fs::remove_dir_all(dir);
    }
}
