//! Looks for the tables of the encoders in the loaded library: nothing of it is given out by name.
//! The methods of OpenH264 write their own names to the journal, so there are strings to start from:
//! string, the function that takes its address, the table where this function stands. The table of
//! libaom begins with the name of the encoder.

use std::ops::Range;

/// Methods of `ISVCEncoder` (`codec_api.h`) by their place in the table.
pub const INITIALIZE_EXT: usize = 1;
pub const UNINITIALIZE: usize = 3;
pub const ENCODE_FRAME: usize = 4;
pub const FORCE_INTRA_FRAME: usize = 6;
pub const SET_OPTION: usize = 7;

/// A string of each method. They have to stand in one table exactly at these places, otherwise this
/// is another version of the library and it is left alone.
const METHODS: [(usize, &[u8]); 4] = [
    (
        INITIALIZE_EXT,
        b"CWelsH264SVCEncoder::InitializeExt(), invalid argv",
    ),
    (
        UNINITIALIZE,
        b"CWelsH264SVCEncoder::Uninitialize(), openh264 codec",
    ),
    (
        ENCODE_FRAME,
        b"CWelsH264SVCEncoder::EncodeFrame(), cmInitParaError",
    ),
    (
        FORCE_INTRA_FRAME,
        b"CWelsH264SVCEncoder::ForceIntraFrame(),nothing to do",
    ),
];

fn u16_at(image: &[u8], at: usize) -> Option<usize> {
    let b = image.get(at..at.checked_add(2)?)?;
    Some(usize::from(u16::from_le_bytes(b.try_into().ok()?)))
}

pub fn u32_at(image: &[u8], at: usize) -> Option<usize> {
    let b = image.get(at..at.checked_add(4)?)?;
    Some(u32::from_le_bytes(b.try_into().ok()?) as usize)
}

/// A section of the image by name, where it lies in memory.
pub fn section(image: &[u8], name: &[u8]) -> Option<Range<usize>> {
    let pe = u32_at(image, 0x3c)?;
    let count = u16_at(image, pe + 6)?;
    let first = pe + 24 + u16_at(image, pe + 20)?;
    (0..count).find_map(|i| {
        let at = first + 40 * i;
        let title = image.get(at..at + 8)?;
        if title.strip_prefix(name)?.iter().any(|b| *b != 0) {
            return None;
        }
        let start = u32_at(image, at + 12)?;
        let end = start + u32_at(image, at + 8)?;
        (end <= image.len()).then_some(start..end)
    })
}

pub fn find(image: &[u8], within: &Range<usize>, what: &[u8]) -> Option<usize> {
    image[within.clone()]
        .windows(what.len())
        .position(|w| w == what)
        .map(|i| within.start + i)
}

/// The start of the function with the code at `at`, from the table of functions that Windows keeps
/// for exceptions.
fn function(image: &[u8], pdata: &Range<usize>, at: usize) -> Option<usize> {
    const ENTRY: usize = 12;
    /// The function goes on from another piece, whose entry follows.
    const CHAINED: u8 = 4;
    let (mut low, mut high) = (0, pdata.len() / ENTRY);
    while low < high {
        let middle = (low + high) / 2;
        if u32_at(image, pdata.start + middle * ENTRY)? <= at {
            low = middle + 1;
        } else {
            high = middle;
        }
    }
    let mut entry = pdata.start + low.checked_sub(1)? * ENTRY;
    if at >= u32_at(image, entry + 4)? {
        return None;
    }
    for _ in 0..32 {
        let info = u32_at(image, entry + 8)?;
        if image.get(info)? >> 3 & CHAINED == 0 {
            return u32_at(image, entry);
        }
        let codes = usize::from(*image.get(info + 2)?);
        entry = info + 4 + 2 * codes.next_multiple_of(2);
    }
    None
}

/// The place of the method table in the loaded library `image`, which lies at the address `base`.
pub fn find_table(image: &[u8], base: usize) -> Option<usize> {
    let text = section(image, b".text")?;
    let rdata = section(image, b".rdata")?;
    let pdata = section(image, b".pdata")?;
    let mut strings = [0; METHODS.len()];
    for (place, (_, string)) in strings.iter_mut().zip(METHODS) {
        *place = find(image, &rdata, string)?;
    }
    // `lea reg, [rip + distance]`: the distance counts from the end of the command.
    let mut functions = [None; METHODS.len()];
    let code = &image[text.clone()];
    for (i, w) in code.windows(7).enumerate() {
        if !matches!(w[0], 0x48 | 0x4c) || w[1] != 0x8d || w[2] & 0xc7 != 0x05 {
            continue;
        }
        let distance = i32::from_le_bytes([w[3], w[4], w[5], w[6]]);
        let end = text.start + i + 7;
        let Some(target) = end.checked_add_signed(distance as isize) else {
            continue;
        };
        if let Some(n) = strings.iter().position(|s| *s == target) {
            functions[n] = functions[n].or(function(image, &pdata, end - 7));
        }
    }
    let address = |n: usize| Some((base + functions[n]?).to_le_bytes());
    let (first, _) = METHODS[0];
    let start = address(0)?;
    let mut from = rdata.clone();
    while let Some(at) = find(image, &from, &start) {
        let table = at - 8 * first;
        let fits = METHODS.iter().enumerate().all(|(n, (slot, _))| {
            let at = table + 8 * slot;
            address(n).is_some_and(|a| image.get(at..at + 8) == Some(&a[..]))
        });
        if fits && at % 8 == 0 {
            return Some(table);
        }
        from.start = at + 1;
    }
    None
}

/// The library `image`, which lies at the address `base`.
pub struct Library<'a> {
    pub image: &'a [u8],
    pub base: usize,
}

impl Library<'_> {
    pub fn u32(&self, at: usize) -> Option<usize> {
        u32_at(self.image, at)
    }

    /// Where the pointer at this place leads, as a place in the image.
    pub fn follow(&self, at: usize) -> Option<usize> {
        let b = self.image.get(at..at.checked_add(8)?)?;
        (u64::from_le_bytes(b.try_into().ok()?) as usize).checked_sub(self.base)
    }

    /// Places in read-only data that point at the string that begins with `text` (`whole`: to its
    /// end).
    pub fn pointers(&self, text: &[u8]) -> Vec<usize> {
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

    pub fn text_at(&self, at: usize, text: &[u8]) -> bool {
        self.follow(at)
            .and_then(|s| self.image.get(s..s + text.len()))
            == Some(text)
    }

    pub fn code_at(&self, at: usize) -> bool {
        section(self.image, b".text")
            .is_some_and(|text| self.follow(at).is_some_and(|f| text.contains(&f)))
    }
}

/// `aom_codec_iface` of libaom: functions by their place, in bytes.
pub const AOM_INIT: usize = 0x10;
pub const AOM_DESTROY: usize = 0x18;
pub const AOM_ENCODE: usize = 0x60;
pub const AOM_GET_FRAME: usize = 0x68;
pub const AOM_SET_CONFIG: usize = 0x70;

/// Places in the image.
#[derive(Debug, PartialEq, Eq)]
pub struct Aom {
    /// The table of the encoder.
    pub functions: usize,
    /// The function that tells the quantizer of the last frame.
    pub quantizer: usize,
}

/// The encoder of AV1. The structures of another version could differ, so it is left alone.
pub fn find_aom(image: &[u8], base: usize) -> Option<Aom> {
    /// `AOM_CODEC_INTERNAL_ABI_VERSION`.
    const ABI: usize = 7;
    /// The list of other functions: pairs of a number and a function, the last one is empty.
    const LIST: usize = 0x20;
    /// `AOME_GET_LAST_QUANTIZER`.
    const QUANTIZER: usize = 19;
    let library = Library { image, base };
    library
        .pointers(b"AOMedia Project AV1 Encoder 3.14.")
        .into_iter()
        .filter(|&at| {
            library.u32(at + 8) == Some(ABI)
                && [
                    AOM_INIT,
                    AOM_DESTROY,
                    AOM_ENCODE,
                    AOM_GET_FRAME,
                    AOM_SET_CONFIG,
                ]
                .iter()
                .all(|slot| library.code_at(at + slot))
        })
        .find_map(|functions| {
            let list = library.follow(functions + LIST)?;
            let quantizer = (0..)
                .map(|i| list + 16 * i)
                .take_while(|&at| library.code_at(at + 8))
                .find(|&at| library.u32(at) == Some(QUANTIZER))?;
            Some(Aom {
                functions,
                quantizer: quantizer + 8,
            })
        })
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;

    const BASE: usize = 0x1_8000_0000;
    const TEXT: usize = 0x1000;
    const RDATA: usize = 0x2000;
    const PDATA: usize = 0x3000;

    fn put(image: &mut [u8], at: usize, bytes: &[u8]) {
        image[at..at + bytes.len()].copy_from_slice(bytes);
    }

    /// An empty library with these sections, each of 0x1000 bytes.
    pub fn sections(list: &[(&str, usize)]) -> Vec<u8> {
        let mut image = vec![0; 0x4000];
        put(&mut image, 0x3c, &0x80u32.to_le_bytes());
        put(&mut image, 0x80 + 6, &(list.len() as u16).to_le_bytes());
        put(&mut image, 0x80 + 20, &0u16.to_le_bytes());
        for (i, (name, start)) in list.iter().enumerate() {
            let at = 0x80 + 24 + 40 * i;
            put(&mut image, at, name.as_bytes());
            let size = if *name == ".pdata" { 4 * 12 } else { 0x1000 };
            put(&mut image, at + 8, &(size as u32).to_le_bytes());
            put(&mut image, at + 12, &(*start as u32).to_le_bytes());
        }
        image
    }

    /// A small library: four functions of 0x40 bytes, each takes the address of its string.
    fn library(order: [usize; 4]) -> Vec<u8> {
        let mut image = sections(&[(".text", TEXT), (".rdata", RDATA), (".pdata", PDATA)]);
        for (n, (_, string)) in METHODS.iter().enumerate() {
            let text = RDATA + 0x100 * (n + 1);
            put(&mut image, text, string);
            let start = TEXT + 0x40 * n;
            let distance = (text as i32) - (start as i32 + 0x10 + 7);
            put(&mut image, start + 0x10, &[0x4c, 0x8d, 0x05]);
            put(&mut image, start + 0x13, &distance.to_le_bytes());
            let entry = PDATA + 12 * n;
            put(&mut image, entry, &(start as u32).to_le_bytes());
            put(&mut image, entry + 4, &(start as u32 + 0x40).to_le_bytes());
            put(&mut image, entry + 8, &(RDATA as u32 + 0x800).to_le_bytes());
        }
        for (n, slot) in order.into_iter().enumerate() {
            let method = BASE + TEXT + 0x40 * n;
            put(&mut image, RDATA + 0x900 + 8 * slot, &method.to_le_bytes());
        }
        image
    }

    #[test]
    fn the_table_is_found_by_the_strings_of_its_methods() {
        let image = library(METHODS.map(|(slot, _)| slot));
        assert_eq!(find_table(&image, BASE), Some(RDATA + 0x900));
    }

    #[test]
    fn a_table_in_another_order_is_left_alone() {
        assert_eq!(find_table(&library([1, 4, 3, 6]), BASE), None);
        assert_eq!(find_table(&[0; 0x4000], BASE), None);
        assert_eq!(find_table(&[], BASE), None);
    }

    fn aom() -> Vec<u8> {
        let mut image = sections(&[(".text", TEXT), (".rdata", RDATA)]);
        let to = |place: usize| (BASE + place).to_le_bytes();
        put(&mut image, RDATA, b"AOMedia Project AV1 Encoder 3.14.1\0");
        let table = RDATA + 0x100;
        put(&mut image, table, &to(RDATA));
        put(&mut image, table + 8, &7u32.to_le_bytes());
        for slot in [
            AOM_INIT,
            AOM_DESTROY,
            AOM_ENCODE,
            AOM_GET_FRAME,
            AOM_SET_CONFIG,
        ] {
            put(&mut image, table + slot, &to(TEXT + slot));
        }
        put(&mut image, table + 0x20, &to(RDATA + 0x200));
        for (i, number) in [232u32, 7, 19].into_iter().enumerate() {
            put(&mut image, RDATA + 0x200 + 16 * i, &number.to_le_bytes());
            put(&mut image, RDATA + 0x208 + 16 * i, &to(TEXT + 0x200 + i));
        }
        image
    }

    #[test]
    fn the_encoder_of_av1_is_found_by_its_name() {
        let expected = Aom {
            functions: RDATA + 0x100,
            quantizer: RDATA + 0x228,
        };
        assert_eq!(find_aom(&aom(), BASE), Some(expected));
    }

    #[test]
    fn another_encoder_of_av1_is_left_alone() {
        let mut other = aom();
        put(&mut other, RDATA + 0x108, &8u32.to_le_bytes());
        assert_eq!(find_aom(&other, BASE), None);
        let mut short = aom();
        put(&mut short, RDATA + 0x228, &0u64.to_le_bytes());
        assert_eq!(find_aom(&short, BASE), None);
        assert_eq!(find_aom(&[], BASE), None);
    }

    /// The library from `KOKSHA_WEBRTC_DLL`, with pointers for the address `base`.
    pub fn real_library(base: usize) -> Vec<u8> {
        let path = std::env::var_os("KOKSHA_WEBRTC_DLL").expect("KOKSHA_WEBRTC_DLL");
        let file = std::fs::read(path).expect("the library");
        // Lays the sections out the way Windows does.
        let pe = u32_at(&file, 0x3c).expect("pe");
        let mut image = vec![0; u32_at(&file, pe + 24 + 56).expect("size")];
        put(&mut image, 0, &file[..0x400]);
        let first = pe + 24 + u16_at(&file, pe + 20).expect("header");
        for i in 0..u16_at(&file, pe + 6).expect("sections") {
            let at = |field| u32_at(&file, first + 40 * i + field).expect("section");
            let size = at(16).min(at(8));
            put(&mut image, at(12), &file[at(20)..at(20) + size]);
        }
        let own = &file[pe + 24 + 24..pe + 24 + 32];
        assert_eq!(own, base.to_le_bytes(), "the address of the library");
        image
    }

    /// `KOKSHA_WEBRTC_DLL=<libwebrtc.dll> cargo test --release real_library -- --ignored`: do it
    /// after every update of `flutter_webrtc`.
    #[test]
    #[ignore = "needs the library of the plugin for Windows"]
    fn the_tables_are_found_in_the_real_library() {
        let image = real_library(BASE);
        let started = std::time::Instant::now();
        let (table, aom) = (find_table(&image, BASE), find_aom(&image, BASE));
        println!("{table:x?}, {aom:x?} in {:?}", started.elapsed());
        assert!(table.is_some() && aom.is_some());
    }
}
