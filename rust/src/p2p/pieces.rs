//! A file in pieces: hashes when sending, reading and writing pieces, continuing an unfinished
//! download, the name of the finished file.

use std::fs::File;
use std::io::{Read, Seek, SeekFrom, Write};
use std::path::{Path, PathBuf};

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

use super::failed;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

/// Piece size.
pub const PIECE: u64 = 1024 * 1024;
/// Pieces in a file (1 TiB): the list of hashes stays within a reasonable 32 MB.
const MAX_PIECES: u64 = 1024 * 1024;
const HASH: usize = 32;

/// Description of the file in a message (`p2p`).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Meta {
    pub id: String,
    pub name: String,
    pub mime: String,
    pub size: u64,
    pub piece: u64,
    pub root: String,
    /// The sender's device that has the file.
    pub owner: String,
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

fn io(e: std::io::Error) -> CoreError {
    CoreError::new(CoreErrorKind::Io, e.to_string())
}

impl Meta {
    /// The description from someone's message is good for downloading.
    pub fn is_valid(&self) -> bool {
        let hex_of = |s: &str, len| s.len() == len && s.bytes().all(|b| b.is_ascii_hexdigit());
        hex_of(&self.id, 32)
            && hex_of(&self.root, 64)
            && self.piece == PIECE
            && self.size > 0
            && self.size.div_ceil(PIECE) <= MAX_PIECES
    }

    pub fn pieces(&self) -> u32 {
        u32::try_from(self.size.div_ceil(self.piece)).unwrap_or(u32::MAX)
    }

    pub fn piece_len(&self, i: u32) -> usize {
        let start = u64::from(i) * self.piece;
        usize::try_from(self.size.saturating_sub(start).min(self.piece)).unwrap_or(0)
    }

    /// Length of the list of hashes, bytes.
    pub fn hashes_len(&self) -> usize {
        self.pieces() as usize * HASH
    }

    pub fn hashes_ok(&self, hashes: &[u8]) -> bool {
        hashes.len() == self.hashes_len() && hex(&Sha256::digest(hashes)) == self.root
    }
}

pub fn piece_ok(hashes: &[u8], i: u32, data: &[u8]) -> bool {
    let at = i as usize * HASH;
    hashes
        .get(at..at + HASH)
        .is_some_and(|h| Sha256::digest(data)[..] == *h)
}

/// Hashes of all pieces of the file in a row, their root and the file size.
pub fn hash_file(path: &Path) -> CoreResult<(Vec<u8>, String, u64)> {
    let mut f = File::open(path).map_err(io)?;
    let size = f.metadata().map_err(io)?.len();
    if size == 0 {
        return Err(failed("the file is empty"));
    }
    if size.div_ceil(PIECE) > MAX_PIECES {
        return Err(failed("the file is larger than 1 TB"));
    }
    let mut hashes = Vec::new();
    let mut read = 0;
    let mut buf = Vec::new();
    loop {
        buf.clear();
        let n = (&mut f).take(PIECE).read_to_end(&mut buf).map_err(io)?;
        if n == 0 {
            break;
        }
        read += n as u64;
        hashes.extend_from_slice(&Sha256::digest(&buf));
    }
    if read != size {
        return Err(failed("the file changed while being read"));
    }
    let root = hex(&Sha256::digest(&hashes));
    Ok((hashes, root, size))
}

pub fn read_piece(path: &Path, meta: &Meta, i: u32) -> CoreResult<Vec<u8>> {
    let mut f = File::open(path).map_err(io)?;
    f.seek(SeekFrom::Start(u64::from(i) * meta.piece))
        .map_err(io)?;
    let mut buf = vec![0; meta.piece_len(i)];
    f.read_exact(&mut buf).map_err(io)?;
    Ok(buf)
}

/// The file is in place and has the same size.
pub fn is_intact(path: &Path, meta: &Meta) -> bool {
    std::fs::metadata(path).is_ok_and(|m| m.is_file() && m.len() == meta.size)
}

/// The unfinished file next to the future finished one.
pub struct Part {
    file: File,
    path: PathBuf,
}

pub fn part_path(dir: &Path, meta: &Meta) -> PathBuf {
    dir.join(format!("{}.part", meta.id))
}

impl Part {
    /// Opens (or creates) the unfinished file and finds the pieces it does not have yet.
    pub fn open(dir: &Path, meta: &Meta, hashes: &[u8]) -> CoreResult<(Self, Vec<u32>)> {
        std::fs::create_dir_all(dir).map_err(io)?;
        let path = part_path(dir, meta);
        let mut file = File::options()
            .read(true)
            .write(true)
            .create(true)
            .truncate(false)
            .open(&path)
            .map_err(io)?;
        let had = file.metadata().map_err(io)?.len();
        let mut missing = Vec::new();
        let mut buf = Vec::new();
        for i in 0..meta.pieces() {
            let len = meta.piece_len(i);
            let start = u64::from(i) * meta.piece;
            if start + len as u64 <= had {
                buf.resize(len, 0);
                file.seek(SeekFrom::Start(start)).map_err(io)?;
                file.read_exact(&mut buf).map_err(io)?;
                if piece_ok(hashes, i, &buf) {
                    continue;
                }
            }
            missing.push(i);
        }
        if had > meta.size {
            file.set_len(meta.size).map_err(io)?;
        }
        Ok((Self { file, path }, missing))
    }

    pub fn write(&mut self, meta: &Meta, i: u32, data: &[u8]) -> CoreResult<()> {
        self.file
            .seek(SeekFrom::Start(u64::from(i) * meta.piece))
            .map_err(io)?;
        self.file.write_all(data).map_err(io)
    }

    /// Everything is downloaded: the file gets its name.
    pub fn finish(self, dir: &Path, meta: &Meta) -> CoreResult<PathBuf> {
        self.file.sync_all().map_err(io)?;
        drop(self.file);
        let dest = free_name(dir, &safe_name(&meta.name));
        std::fs::rename(&self.path, &dest).map_err(io)?;
        Ok(dest)
    }
}

/// A name from someone's message without paths and characters Windows does not accept.
pub fn safe_name(name: &str) -> String {
    let last = name.rsplit(['/', '\\']).next().unwrap_or_default();
    let clean: String = last
        .chars()
        .map(|c| {
            if c.is_control() || r#"<>:"|?*"#.contains(c) {
                '_'
            } else {
                c
            }
        })
        .collect();
    let clean = clean.trim_matches([' ', '.']);
    // A long name is shortened keeping the extension.
    let (stem, ext) = split_ext(clean);
    let stem: String = stem.chars().take(100).collect();
    let ext: String = ext.chars().take(20).collect();
    let device = stem.split('.').next().unwrap_or_default().to_uppercase();
    let numbered = |p: &str| {
        device
            .strip_prefix(p)
            .is_some_and(|n| n.len() == 1 && n.bytes().all(|b| b.is_ascii_digit()))
    };
    let reserved = matches!(device.as_str(), "CON" | "PRN" | "AUX" | "NUL")
        || numbered("COM")
        || numbered("LPT");
    match (stem.is_empty(), reserved) {
        (true, _) => format!("file{ext}"),
        (_, true) => format!("_{stem}{ext}"),
        _ => format!("{stem}{ext}"),
    }
}

/// `("name", ".extension")`.
fn split_ext(name: &str) -> (&str, &str) {
    match name.rfind('.') {
        Some(at) if at > 0 => name.split_at(at),
        _ => (name, ""),
    }
}

fn free_name(dir: &Path, name: &str) -> PathBuf {
    let (stem, ext) = split_ext(name);
    std::iter::once(name.to_owned())
        .chain((1..).map(|n| format!("{stem} ({n}){ext}")))
        .map(|n| dir.join(n))
        .find(|p| !p.exists())
        .unwrap_or_else(|| dir.join(name))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_from_others_are_safe() {
        assert_eq!(safe_name("../../etc/passwd"), "passwd");
        assert_eq!(safe_name(r"C:\Windows\a?.exe"), "a_.exe");
        assert_eq!(safe_name("con.txt"), "_con.txt");
        assert_eq!(safe_name("com1"), "_com1");
        assert_eq!(safe_name("comet.txt"), "comet.txt");
        assert_eq!(safe_name(".."), "file");
        assert_eq!(safe_name("höhle.tar.gz"), "höhle.tar.gz");
        assert_eq!(
            safe_name(&format!("{}.mkv", "é".repeat(300))),
            format!("{}.mkv", "é".repeat(100))
        );
    }

    #[test]
    fn resumes_partial_file() {
        let dir = std::env::temp_dir().join(crate::crypto::random_id());
        std::fs::create_dir_all(&dir).expect("dir");
        let src = dir.join("src.bin");
        let data: Vec<u8> = (0..PIECE * 2 + 5)
            .map(|i| u8::try_from(i % 251).expect("u8"))
            .collect();
        std::fs::write(&src, &data).expect("write");
        let (hashes, root, size) = hash_file(&src).expect("hash");
        let meta = Meta {
            id: "0".repeat(32),
            name: "src.bin".into(),
            mime: String::new(),
            size,
            piece: PIECE,
            root,
            owner: "d".into(),
        };
        assert!(meta.is_valid() && meta.hashes_ok(&hashes));
        assert_eq!((meta.pieces(), meta.piece_len(2)), (3, 5));

        let (mut part, missing) = Part::open(&dir, &meta, &hashes).expect("open");
        assert_eq!(missing, [0, 1, 2]);
        // The last piece before the others: the gap does not count as downloaded.
        for i in [2, 0] {
            let p = read_piece(&src, &meta, i).expect("piece");
            assert!(piece_ok(&hashes, i, &p) && !piece_ok(&hashes, 1, &p));
            part.write(&meta, i, &p).expect("write");
        }
        drop(part);
        let (mut part, missing) = Part::open(&dir, &meta, &hashes).expect("reopen");
        assert_eq!(missing, [1]);
        let p = read_piece(&src, &meta, 1).expect("piece");
        part.write(&meta, 1, &p).expect("write");
        let done = part.finish(&dir, &meta).expect("finish");
        assert_eq!(done, dir.join("src (1).bin"));
        assert_eq!(std::fs::read(&done).expect("read"), data);
        std::fs::remove_dir_all(&dir).expect("clean");
    }
}
