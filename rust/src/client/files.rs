//! Encrypted files (spec 05 §5.7): encrypted on the device with a random key, the server sees only
//! the size. The key and SHA-256 lie in the attachment of an encrypted message.

use std::path::Path;

use koksha_proto::encoding::{b64_decode_exact, b64_encode};
use koksha_proto::files::{UploadResponse, parse_file_uri};
use sha2::{Digest, Sha256};

use super::{Attachment, Client};
use crate::crypto::aead;
use crate::error::{CoreError, CoreErrorKind, CoreResult};

fn io(e: std::io::Error) -> CoreError {
    CoreError::new(CoreErrorKind::Io, e.to_string())
}

/// SHA-256 in hexadecimal.
pub(super) fn hex_sha256(bytes: &[u8]) -> String {
    hex(&Sha256::digest(bytes))
}

/// Write a file through a temporary one: an unfinished download never looks ready.
pub(super) async fn write_file(dest: &Path, data: Vec<u8>) -> CoreResult<()> {
    if let Some(dir) = dest.parent() {
        tokio::fs::create_dir_all(dir).await.map_err(io)?;
    }
    let tmp = dest.with_extension("part");
    tokio::fs::write(&tmp, data).await.map_err(io)?;
    tokio::fs::rename(&tmp, dest).await.map_err(io)
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

/// File type by extension (for showing pictures and icons).
pub(super) fn guess_mime(name: &str) -> &'static str {
    let ext = name
        .rsplit('.')
        .next()
        .unwrap_or_default()
        .to_ascii_lowercase();
    match ext.as_str() {
        "jpg" | "jpeg" => "image/jpeg",
        "png" => "image/png",
        "gif" => "image/gif",
        "webp" => "image/webp",
        "bmp" => "image/bmp",
        "tgs" => "application/x-tgsticker",
        "mp4" => "video/mp4",
        "webm" => "video/webm",
        "mov" => "video/quicktime",
        "mp3" => "audio/mpeg",
        "ogg" | "oga" => "audio/ogg",
        "wav" => "audio/wav",
        "m4a" | "aac" => "audio/mp4",
        "flac" => "audio/flac",
        "opus" => "audio/ogg",
        "pdf" => "application/pdf",
        "txt" => "text/plain",
        "zip" => "application/zip",
        _ => "application/octet-stream",
    }
}

impl Client {
    /// Encrypts and uploads a file. The attachment then goes to `send_message`.
    pub async fn upload_file(&self, path: &Path) -> CoreResult<Attachment> {
        let data = tokio::fs::read(path).await.map_err(io)?;
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().into_owned())
            .unwrap_or_else(|| "file".into());
        self.upload_bytes(name, data).await
    }

    /// Encrypts and uploads bytes from memory as a file called `name`.
    pub async fn upload_bytes(&self, name: String, data: Vec<u8>) -> CoreResult<Attachment> {
        let key = aead::random_key();
        let sealed = aead::seal(&key, &data);
        let sha256 = hex_sha256(&sealed);
        let r: UploadResponse = self.inner.api.upload(&["files"], sealed).await?;
        Ok(Attachment {
            uri: r.uri,
            mime: guess_mime(&name).to_owned(),
            name,
            size: data.len() as u64,
            key: b64_encode(&key),
            sha256,
        })
    }

    /// Downloads, checks and decrypts an attachment into `dest`.
    pub async fn download_file(&self, att: &Attachment, dest: &Path) -> CoreResult<()> {
        write_file(dest, self.download_bytes(att).await?).await
    }

    /// Downloads, checks and decrypts an attachment into memory.
    pub async fn download_bytes(&self, att: &Attachment) -> CoreResult<Vec<u8>> {
        let (domain, id) = parse_file_uri(&att.uri)
            .ok_or_else(|| CoreError::new(CoreErrorKind::Crypto, "invalid file address"))?;
        let sealed = self.inner.api.download(&["files", domain, id]).await?;
        if hex_sha256(&sealed) != att.sha256 {
            return Err(CoreError::new(
                CoreErrorKind::Crypto,
                "the file is damaged or was substituted",
            ));
        }
        let key = b64_decode_exact::<32>(&att.key)
            .map_err(|_| CoreError::new(CoreErrorKind::Crypto, "the file key is damaged"))?;
        aead::open(&key, &sealed)
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn a_call_recording_is_sound() {
        assert_eq!(super::guess_mime("Call — Anna.m4a"), "audio/mp4");
    }
}
