//! The files of the recognition. They are taken from one commit of TinyASR and checked against the
//! sums below, so nobody can put others in their place.

use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

use sha2::{Digest, Sha256};
use url::Url;

use super::broken;
use crate::error::CoreResult;
use crate::net::Http;

const FROM: &str = "https://raw.githubusercontent.com/dkaraush/tinyasr/82df8aaa266baacd80f54f80459028dd24e55b31/models";

struct Part {
    name: &'static str,
    /// Packed, as it is downloaded.
    size: u64,
    sha256: &'static str,
}

/// Speech in Russian, Ukrainian and English.
const SPEECH: Part = Part {
    name: "en-ru-uk.tzf",
    size: 33_400_935,
    sha256: "5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53",
};
/// Where somebody speaks (Silero VAD).
const VOICE: Part = Part {
    name: "silero_vad.onnx",
    size: 1_936_861,
    sha256: "4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13",
};
/// In which language.
const LANGUAGES: Part = Part {
    name: "tinylid.bin",
    size: 3_878_012,
    sha256: "3c5a84e8ef21c8245f07a9fe1f3ea2c0bf1366b2a2db7ecc26668d491ecf8e79",
};
/// Where a long text is divided.
const PARAGRAPHS: Part = Part {
    name: "tinypar.tpar",
    size: 714_848,
    sha256: "e8b35212b43fd673de7fd86ced813fe44a2b126132a52b1c394d227e04917f4c",
};
const PARTS: [&Part; 4] = [&SPEECH, &VOICE, &LANGUAGES, &PARAGRAPHS];

impl Part {
    /// The name has a piece of the sum: another version of the file is another file.
    fn place(&self, dir: &Path) -> PathBuf {
        dir.join(format!("{}-{}", &self.sha256[..8], self.name))
    }
}

/// How much is downloaded.
pub fn size() -> u64 {
    PARTS.iter().map(|p| p.size).sum()
}

pub fn ready(dir: &Path) -> bool {
    PARTS.iter().all(|p| p.place(dir).is_file())
}

pub struct Files {
    pub speech: PathBuf,
    pub voice: PathBuf,
    pub languages: PathBuf,
    pub paragraphs: PathBuf,
}

impl Files {
    pub fn open(dir: &Path) -> CoreResult<Self> {
        if !ready(dir) {
            return Err(broken("the speech model is not downloaded"));
        }
        Ok(Self {
            speech: SPEECH.place(dir),
            voice: VOICE.place(dir),
            languages: LANGUAGES.place(dir),
            paragraphs: PARAGRAPHS.place(dir),
        })
    }
}

/// Downloads what is missing into `dir`, a folder only for this. `progress` gets the bytes done of
/// [`size`].
pub async fn fetch(dir: &Path, progress: impl Fn(u64)) -> CoreResult<()> {
    fetch_from(FROM, &PARTS, dir, progress).await
}

async fn fetch_from(
    from: &str,
    parts: &[&Part],
    dir: &Path,
    progress: impl Fn(u64),
) -> CoreResult<()> {
    fs::create_dir_all(dir).map_err(broken)?;
    // Parts of an older version and of a download that was cut short.
    for old in fs::read_dir(dir).map_err(broken)?.flatten() {
        if !parts.iter().any(|p| p.place(dir) == old.path()) {
            let _ = fs::remove_file(old.path());
        }
    }
    let mut before = 0;
    for part in parts {
        let place = part.place(dir);
        if !place.is_file() {
            let url = Url::parse(&format!("{from}/{}.gz", part.name)).map_err(broken)?;
            let packed = place.with_extension("part");
            Http::shared()
                .save(url, &packed, part.size, |done| progress(before + done))
                .await?;
            let sha256 = part.sha256;
            tokio::task::spawn_blocking(move || unpack(&packed, &place, sha256))
                .await
                .map_err(broken)??;
        }
        before += part.size;
        progress(before);
    }
    Ok(())
}

fn unpack(packed: &Path, place: &Path, sha256: &str) -> CoreResult<()> {
    let bytes = fs::read(packed).map_err(broken)?;
    let _ = fs::remove_file(packed);
    let sum: String = Sha256::digest(&bytes)
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect();
    if sum != sha256 {
        return Err(broken("the downloaded speech model is damaged"));
    }
    let mut out = Vec::new();
    flate2::read::GzDecoder::new(&bytes[..])
        .read_to_end(&mut out)
        .map_err(broken)?;
    // Under its own name only when whole.
    let whole = place.with_extension("whole");
    fs::write(&whole, out).map_err(broken)?;
    fs::rename(&whole, place).map_err(broken)
}

pub fn remove(dir: &Path) -> CoreResult<()> {
    match fs::remove_dir_all(dir) {
        Err(e) if e.kind() != std::io::ErrorKind::NotFound => Err(broken(e)),
        _ => Ok(()),
    }
}

#[cfg(test)]
mod tests {
    use std::io::Write;
    use std::sync::atomic::{AtomicU64, Ordering};

    use super::*;

    #[tokio::test]
    async fn downloads_checks_and_removes() {
        let mut gz = flate2::write::GzEncoder::new(Vec::new(), flate2::Compression::fast());
        gz.write_all(b"hello").expect("gz");
        let packed = gz.finish().expect("gz");
        let sum: String = Sha256::digest(&packed)
            .iter()
            .map(|b| format!("{b:02x}"))
            .collect();
        let part = |sha256: String| Part {
            name: "x.bin",
            size: packed.len() as u64,
            sha256: sha256.leak(),
        };
        let (good, bad) = (part(sum), part("0".repeat(64)));

        let body = packed.clone();
        let app =
            axum::Router::new().route("/x.bin.gz", axum::routing::get(move || async { body }));
        let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
            .await
            .expect("port");
        let base = format!("http://{}", listener.local_addr().expect("address"));
        tokio::spawn(async move { axum::serve(listener, app).await });

        let dir = std::env::temp_dir().join(format!("koksha-speech-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).expect("folder");
        fs::write(dir.join("old"), "old").expect("old");

        assert!(fetch_from(&base, &[&bad], &dir, |_| {}).await.is_err());
        assert!(!bad.place(&dir).exists());
        let done = AtomicU64::new(0);
        fetch_from(&base, &[&good], &dir, |d| done.store(d, Ordering::Relaxed))
            .await
            .expect("download");
        assert_eq!(fs::read(good.place(&dir)).expect("file"), b"hello");
        assert_eq!(done.load(Ordering::Relaxed), good.size);
        // Nothing else is left.
        assert_eq!(fs::read_dir(&dir).expect("folder").count(), 1);
        remove(&dir).expect("removed");
        remove(&dir).expect("already removed");
        assert!(!dir.exists() && !ready(&dir));
    }
}
