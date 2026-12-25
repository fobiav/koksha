//! The size of a picture from the beginning of a compressed frame.

use crate::encoder::stream::{SPS, kind, pieces};

/// Reads bit by bit, the oldest bit first.
struct Bits<'a> {
    bytes: &'a [u8],
    at: usize,
}

impl Bits<'_> {
    fn bit(&mut self) -> Option<u32> {
        let byte = *self.bytes.get(self.at / 8)?;
        let bit = byte >> (7 - self.at % 8) & 1;
        self.at += 1;
        Some(u32::from(bit))
    }

    fn read(&mut self, count: u32) -> Option<u32> {
        (0..count).try_fold(0, |v, _| Some(v << 1 | self.bit()?))
    }

    /// Exp-Golomb: as many zeros as there are bits after the first one.
    fn golomb(&mut self) -> Option<u32> {
        let mut zeros = 0;
        while self.bit()? == 0 {
            zeros += 1;
            if zeros > 31 {
                return None;
            }
        }
        Some((1 << zeros | self.read(zeros)?) - 1)
    }

    fn signed(&mut self) -> Option<i64> {
        let v = i64::from(self.golomb()?);
        Some(if v % 2 == 0 { -v / 2 } else { (v + 1) / 2 })
    }
}

/// The size of the picture that begins with this frame of H.264. `None`: there are no parameters in
/// it (not a key frame), or this is a rare kind that cards do not decode.
pub fn h264_size(frame: &[u8]) -> Option<(u32, u32)> {
    let sps = pieces(frame).find(|p| kind(p) == SPS)?;
    // A zero after two zeros is written with a 3 in between.
    let mut bytes = Vec::with_capacity(sps.len());
    for &b in sps {
        if !(b == 3 && bytes.ends_with(&[0, 0])) {
            bytes.push(b);
        }
    }
    let profile = *bytes.get(1)?;
    let mut r = Bits {
        bytes: &bytes,
        at: 4 * 8,
    };
    r.golomb()?;
    if matches!(
        profile,
        100 | 110 | 122 | 244 | 44 | 83 | 86 | 118 | 128 | 138 | 139 | 134 | 135
    ) {
        let (colour, luma, chroma) = (r.golomb()?, r.golomb()?, r.golomb()?);
        // Four times less colour, 8 bits, no lossless mode, no scaling lists.
        if colour != 1 || luma != 0 || chroma != 0 || r.bit()? != 0 || r.bit()? != 0 {
            return None;
        }
    }
    r.golomb()?;
    match r.golomb()? {
        0 => {
            r.golomb()?;
        }
        1 => {
            r.bit()?;
            r.signed()?;
            r.signed()?;
            for _ in 0..r.golomb()? {
                r.signed()?;
            }
        }
        _ => {}
    }
    r.golomb()?;
    r.bit()?;
    let width = r.golomb()?.checked_add(1)?.checked_mul(16)?;
    let height = r.golomb()?.checked_add(1)?.checked_mul(16)?;
    // Fields of a television picture.
    if r.bit()? == 0 {
        return None;
    }
    r.bit()?;
    let mut cut = [0; 4];
    if r.bit()? == 1 {
        for side in &mut cut {
            *side = r.golomb()?.checked_mul(2)?;
        }
    }
    // The visible part has to begin in the corner: the picture is taken from there.
    if cut[0] != 0 || cut[2] != 0 {
        return None;
    }
    Some((width.checked_sub(cut[1])?, height.checked_sub(cut[3])?))
}

/// The size of a key frame of VP9 in the usual colours. `None`: not a key frame or a rare kind.
pub fn vp9_size(frame: &[u8]) -> Option<(u32, u32)> {
    let mut r = Bits {
        bytes: frame,
        at: 0,
    };
    let (mark, profile, repeated, not_key) = (r.read(2)?, r.read(2)?, r.bit()?, r.bit()?);
    if mark != 2 || profile != 0 || repeated != 0 || not_key != 0 {
        return None;
    }
    // Whether it is shown, resilience, the mark of a key frame.
    if r.bit()? == 0 || r.read(1).is_none() || r.read(24)? != 0x49_83_42 {
        return None;
    }
    const RGB: u32 = 7;
    if r.read(3)? == RGB {
        return None;
    }
    r.bit()?;
    Some((r.read(16)? + 1, r.read(16)? + 1))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Writes bits for the tests.
    #[derive(Default)]
    struct Writer(Vec<bool>);

    impl Writer {
        fn bits(mut self, value: u32, count: u32) -> Self {
            self.0.extend((0..count).rev().map(|i| value >> i & 1 == 1));
            self
        }

        fn golomb(self, value: u32) -> Self {
            let len = (value + 1).ilog2();
            self.bits(0, len).bits(value + 1, len + 1)
        }

        fn bytes(self) -> Vec<u8> {
            self.0
                .chunks(8)
                .map(|c| {
                    c.iter()
                        .enumerate()
                        .fold(0, |b, (i, on)| b | u8::from(*on) << (7 - i))
                })
                .collect()
        }
    }

    fn sps(profile: u32) -> Vec<u8> {
        let mut w = Writer::default()
            .bits(0x67, 8)
            .bits(profile, 8)
            .bits(0, 8)
            .bits(40, 8)
            .golomb(0);
        if profile == 100 {
            w = w.golomb(1).golomb(0).golomb(0).bits(0, 2);
        }
        // 120 × 68 blocks, the last 8 rows are cut off.
        let bytes = w
            .golomb(0)
            .golomb(2)
            .golomb(1)
            .bits(0, 1)
            .golomb(119)
            .golomb(67)
            .bits(1, 1)
            .bits(1, 1)
            .bits(1, 1)
            .golomb(0)
            .golomb(0)
            .golomb(0)
            .golomb(4)
            .bits(1, 1)
            .bytes();
        [&[0, 0, 0, 1][..], &bytes].concat()
    }

    #[test]
    fn the_size_of_an_h264_picture() {
        for profile in [66, 100] {
            let mut frame = sps(profile);
            frame.extend([0, 0, 0, 1, 0x68, 1, 0, 0, 1, 0x65, 9]);
            assert_eq!(h264_size(&frame), Some((1920, 1080)), "{profile}");
        }
        assert_eq!(h264_size(&[0, 0, 0, 1, 0x41, 5, 5]), None);
        assert_eq!(h264_size(&sps(66)[..9]), None);
        assert_eq!(h264_size(&[]), None);
    }

    #[test]
    fn the_size_of_a_vp9_picture() {
        let key = |profile, kind| {
            Writer::default()
                .bits(2, 2)
                .bits(profile, 2)
                .bits(0, 1)
                .bits(kind, 1)
                .bits(1, 1)
                .bits(0, 1)
                .bits(0x49_83_42, 24)
                .bits(2, 3)
                .bits(0, 1)
                .bits(2559, 16)
                .bits(1439, 16)
                .bits(0, 8)
                .bytes()
        };
        assert_eq!(vp9_size(&key(0, 0)), Some((2560, 1440)));
        assert_eq!(vp9_size(&key(0, 1)), None);
        assert_eq!(vp9_size(&key(2, 0)), None);
        assert_eq!(vp9_size(&key(0, 0)[..7]), None);
        assert_eq!(vp9_size(&[]), None);
    }
}
