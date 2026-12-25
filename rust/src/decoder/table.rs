//! Looks for the tables of the decoders in the loaded library by the names that lie in them. Each
//! table is checked against what this version of the library has at the same places: another version
//! is left alone.

use crate::encoder::table::{find, section, u32_at};

/// `FFCodec` of FFmpeg: functions by their place, in bytes.
pub const H264_DECODE: usize = 0x88;
pub const H264_CLOSE: usize = 0x90;
/// `vpx_codec_iface` of libvpx.
pub const VP9_DESTROY: usize = 0x18;
pub const VP9_DECODE: usize = 0x38;
pub const VP9_GET_FRAME: usize = 0x40;
pub const VP9_SET_MEMORY: usize = 0x48;

/// Places of the tables in the image.
#[derive(Debug, PartialEq, Eq)]
pub struct Tables {
    pub h264: usize,
    /// The function with which FFmpeg asks for the memory of a picture.
    pub memory: usize,
    pub vp9: usize,
}

/// The library `image`, which lies at the address `base`.
struct Library<'a> {
    image: &'a [u8],
    base: usize,
}

impl Library<'_> {
    fn u32(&self, at: usize) -> Option<usize> {
        u32_at(self.image, at)
    }

    /// Where the pointer at this place leads, as a place in the image.
    fn follow(&self, at: usize) -> Option<usize> {
        let b = self.image.get(at..at.checked_add(8)?)?;
        (u64::from_le_bytes(b.try_into().ok()?) as usize).checked_sub(self.base)
    }

    /// Places in read-only data that point at the string that begins with `text` (`whole`: to its
    /// end).
    fn pointers(&self, text: &[u8]) -> Vec<usize> {
        let Some(data) = section(self.image, b".rdata") else {
            return Vec::new();
        };
        let Some(string) = find(self.image, &data, text) else {
            return Vec::new();
        };
        let address = (self.base + string).to_le_bytes();
        let mut from = data;
        let mut found = Vec::new();
        while let Some(at) = find(self.image, &from, &address) {
            if at % 8 == 0 {
                found.push(at);
            }
            from.start = at + 1;
        }
        found
    }

    fn text_at(&self, at: usize, text: &[u8]) -> bool {
        self.follow(at)
            .and_then(|s| self.image.get(s..s + text.len()))
            == Some(text)
    }

    fn code_at(&self, at: usize) -> bool {
        section(self.image, b".text")
            .is_some_and(|text| self.follow(at).is_some_and(|f| text.contains(&f)))
    }

    fn h264(&self) -> Option<usize> {
        /// `AV_CODEC_ID_H264`.
        const ID: usize = 27;
        /// The size of the decoder's own data: it tells versions apart.
        const OWN: usize = 0xd090;
        self.pointers(b"H.264 / AVC / MPEG-4 AVC / MPEG-4 part 10\0")
            .into_iter()
            .filter_map(|long_name| long_name.checked_sub(8))
            .find(|&at| {
                self.text_at(at, b"h264\0")
                    && self.u32(at + 0x10) == Some(0)
                    && self.u32(at + 0x14) == Some(ID)
                    && self.u32(at + 0x64) == Some(OWN)
                    && self.code_at(at + H264_DECODE)
                    && self.code_at(at + H264_CLOSE)
            })
    }

    /// `ff_get_buffer`: by the way it begins and by its complaint.
    fn memory(&self) -> Option<usize> {
        const BEGINNING: &[u8] = &[
            0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x55, 0x53, 0x48, 0x83, 0xec, 0x38, 0x48, 0x8b,
            0x41, 0x10, 0xf6, 0x40, 0x63, 0x01,
        ];
        const LONG: usize = 0x3c8;
        /// `lea r8, [rip + …]`.
        const ADDRESS: &[u8] = &[0x4c, 0x8d, 0x05];
        const SAYS: &[u8] = b"\0get_buffer() failed\n\0";
        let mut from = section(self.image, b".text")?;
        while let Some(at) = find(self.image, &from, BEGINNING) {
            let body = self.image.get(at..at + LONG)?;
            let says = (0..LONG - 7)
                .filter(|&i| body[i..].starts_with(ADDRESS))
                .any(|i| {
                    let way =
                        i32::from_le_bytes([body[i + 3], body[i + 4], body[i + 5], body[i + 6]]);
                    (at + i + 7)
                        .checked_add_signed(way as isize)
                        .and_then(|to| self.image.get(to.checked_sub(1)?..)?.get(..SAYS.len()))
                        == Some(SAYS)
                });
            if says {
                return Some(at);
            }
            from.start = at + 1;
        }
        None
    }

    fn vp9(&self) -> Option<usize> {
        /// `VPX_CODEC_INTERNAL_ABI_VERSION`.
        const ABI: usize = 5;
        self.pointers(b"WebM Project VP9 Decoder v1.16.")
            .into_iter()
            .find(|&at| {
                self.u32(at + 8) == Some(ABI)
                    && [VP9_DESTROY, VP9_DECODE, VP9_GET_FRAME, VP9_SET_MEMORY]
                        .iter()
                        .all(|slot| self.code_at(at + slot))
            })
    }
}

pub fn find_tables(image: &[u8], base: usize) -> Option<Tables> {
    let library = Library { image, base };
    Some(Tables {
        h264: library.h264()?,
        memory: library.memory()?,
        vp9: library.vp9()?,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::encoder::table::tests::{real_library, sections};

    const BASE: usize = 0x1_8000_0000;
    const TEXT: usize = 0x1000;
    const DATA: usize = 0x2000;
    const MEMORY: usize = TEXT + 0x600;

    fn put(image: &mut [u8], at: usize, bytes: &[u8]) {
        image[at..at + bytes.len()].copy_from_slice(bytes);
    }

    fn library() -> Vec<u8> {
        let mut image = sections(&[(".text", TEXT), (".rdata", DATA)]);
        let to = |place: usize| (BASE + place).to_le_bytes();
        put(&mut image, DATA + 0x10, b"h264\0");
        put(
            &mut image,
            DATA + 0x20,
            b"H.264 / AVC / MPEG-4 AVC / MPEG-4 part 10\0",
        );
        put(
            &mut image,
            DATA + 0x60,
            b"WebM Project VP9 Decoder v1.16.0-132\0",
        );
        // The same names stand in the list of codecs too.
        for at in [DATA + 0x100, DATA + 0x200] {
            put(&mut image, at, &to(DATA + 0x10));
            put(&mut image, at + 8, &to(DATA + 0x20));
        }
        let h264 = DATA + 0x200;
        put(&mut image, h264 + 0x14, &27u32.to_le_bytes());
        put(&mut image, h264 + 0x64, &0xd090u32.to_le_bytes());
        for slot in [H264_DECODE, H264_CLOSE] {
            put(&mut image, h264 + slot, &to(TEXT + slot));
        }
        // The same beginning stands in other functions.
        for at in [TEXT + 0x100, MEMORY] {
            put(
                &mut image,
                at,
                &[
                    0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x55, 0x53, 0x48, 0x83, 0xec, 0x38, 0x48,
                    0x8b, 0x41, 0x10, 0xf6, 0x40, 0x63, 0x01,
                ],
            );
        }
        put(&mut image, DATA + 0x90, b"get_buffer() failed\n\0");
        put(&mut image, MEMORY + 0x20, &[0x4c, 0x8d, 0x05]);
        let way = (DATA + 0x90 - (MEMORY + 0x27)) as u32;
        put(&mut image, MEMORY + 0x23, &way.to_le_bytes());
        let vp9 = DATA + 0x400;
        put(&mut image, vp9, &to(DATA + 0x60));
        put(&mut image, vp9 + 8, &5u32.to_le_bytes());
        for slot in [VP9_DESTROY, VP9_DECODE, VP9_GET_FRAME, VP9_SET_MEMORY] {
            put(&mut image, vp9 + slot, &to(TEXT + slot));
        }
        image
    }

    #[test]
    fn the_tables_are_found_by_the_names_in_them() {
        let expected = Tables {
            h264: DATA + 0x200,
            memory: MEMORY,
            vp9: DATA + 0x400,
        };
        assert_eq!(find_tables(&library(), BASE), Some(expected));
    }

    #[test]
    fn another_version_is_left_alone() {
        let mut image = library();
        put(&mut image, DATA + 0x264, &0xd098u32.to_le_bytes());
        assert_eq!(find_tables(&image, BASE), None);
        let mut image = library();
        put(&mut image, DATA + 0x408, &6u32.to_le_bytes());
        assert_eq!(find_tables(&image, BASE), None);
        assert_eq!(find_tables(&[], BASE), None);
    }

    /// See the same test of the encoder.
    #[test]
    #[ignore = "needs the library of the plugin for Windows"]
    fn the_decoders_are_found_in_the_real_library() {
        let tables = find_tables(&real_library(BASE), BASE);
        println!("{tables:x?}");
        assert!(tables.is_some());
    }
}
