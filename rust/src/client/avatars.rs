//! Avatars of people, groups and servers (spec 01 §1.5): unencrypted pictures whose file `id` is
//! the SHA-256 of their bytes, so a substitution is seen without a key.

use std::path::Path;

use koksha_proto::files::{UploadResponse, parse_file_uri};
use koksha_proto::room::{PatchRoomRequest, RoomSummary};

use super::Client;
use super::files::{hex_sha256, write_file};
use crate::error::{CoreError, CoreErrorKind, CoreResult};
use crate::net::Method;

/// Larger is not an avatar: such a file is neither uploaded nor shown.
pub const AVATAR_MAX_BYTES: usize = 1024 * 1024;

pub(crate) fn check_avatar(data: &[u8]) -> CoreResult<()> {
    let known = data.starts_with(b"\x89PNG")
        || data.starts_with(b"\xff\xd8\xff")
        || (data.starts_with(b"RIFF") && data.get(8..12) == Some(b"WEBP"));
    if !known || data.len() > AVATAR_MAX_BYTES {
        return Err(CoreError::new(
            CoreErrorKind::Io,
            "avatar: PNG, JPEG or WebP up to 1 MB",
        ));
    }
    Ok(())
}

impl Client {
    /// Address of a person's picture from the profile cache (`koksha-file://…`), if there is one.
    pub fn avatar_of(&self, address: &str) -> Option<String> {
        self.cached_profile(address).and_then(|p| p.avatar)
    }

    /// Download an avatar to `dest`; a picture with a wrong hash is not saved.
    pub async fn download_avatar(&self, uri: &str, dest: &Path) -> CoreResult<()> {
        let (domain, id) = parse_file_uri(uri)
            .ok_or_else(|| CoreError::new(CoreErrorKind::Crypto, "invalid file address"))?;
        let data = self.inner.api.download(&["files", domain, id]).await?;
        if hex_sha256(&data) != id {
            return Err(CoreError::new(
                CoreErrorKind::Crypto,
                "the file is damaged or was substituted",
            ));
        }
        check_avatar(&data)?;
        write_file(dest, data).await
    }

    /// Set (`None` removes) the picture of a group or server.
    pub async fn set_room_avatar(&self, room_id: &str, image: Option<Vec<u8>>) -> CoreResult<()> {
        let avatar = match image {
            Some(data) => {
                check_avatar(&data)?;
                let r: UploadResponse = self.inner.api.upload(&["files"], data).await?;
                r.uri
            }
            None => String::new(),
        };
        let req = PatchRoomRequest {
            avatar: Some(avatar),
            ..PatchRoomRequest::default()
        };
        let _: RoomSummary = self
            .inner
            .api
            .send(Method::PATCH, &["rooms", room_id], &req)
            .await?;
        Ok(())
    }
}
