//! System clipboard: pictures and files (Flutter handles text itself). Computers only.

/// A picture: rows from top to bottom, RGBA not multiplied by opacity.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Picture {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
mod imp {
    use std::borrow::Cow;
    use std::sync::Mutex;

    use arboard::{Clipboard, ImageData};

    use super::Picture;

    /// Lives all the time: on Linux the app itself serves what was copied.
    static CLIPBOARD: Mutex<Option<Clipboard>> = Mutex::new(None);

    fn with<T>(f: impl FnOnce(&mut Clipboard) -> Result<T, arboard::Error>) -> Option<T> {
        let mut guard = CLIPBOARD.lock().unwrap_or_else(|e| e.into_inner());
        if guard.is_none() {
            *guard = Clipboard::new().ok();
        }
        f(guard.as_mut()?).ok()
    }

    pub fn image() -> Option<Picture> {
        let i = with(|c| c.get_image())?;
        Some(Picture {
            width: i.width as u32,
            height: i.height as u32,
            rgba: i.bytes.into_owned(),
        })
    }

    pub fn files() -> Vec<String> {
        with(|c| c.get().file_list())
            .unwrap_or_default()
            .into_iter()
            .filter(|p| p.is_file())
            .map(|p| p.to_string_lossy().into_owned())
            .collect()
    }

    pub fn set_image(p: Picture) -> bool {
        with(|c| {
            c.set_image(ImageData {
                width: p.width as usize,
                height: p.height as usize,
                bytes: Cow::Owned(p.rgba),
            })
        })
        .is_some()
    }
}

#[cfg(any(target_os = "android", target_os = "ios"))]
mod imp {
    use super::Picture;

    pub fn image() -> Option<Picture> {
        None
    }

    pub fn files() -> Vec<String> {
        Vec::new()
    }

    pub fn set_image(_p: Picture) -> bool {
        false
    }
}

pub use imp::{files, image, set_image};
