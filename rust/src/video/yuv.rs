//! Pictures as the codecs of Android give them: YUV 4:2:0 in three planes, whose points may lie apart.

use super::rgb;

pub struct Plane<'a> {
    pub data: &'a [u8],
    /// Bytes from a row to the next one.
    pub row: usize,
    /// Bytes from a point to the next one.
    pub step: usize,
}

impl Plane<'_> {
    fn line(&self, y: usize, points: usize) -> Option<impl Iterator<Item = u8>> {
        let start = y * self.row;
        let end = start + points.checked_sub(1)? * self.step + 1;
        Some(
            self.data
                .get(start..end)?
                .iter()
                .step_by(self.step)
                .copied(),
        )
    }
}

/// Where a plane begins, and the steps of [`Plane`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Place {
    from: usize,
    step: usize,
    row: usize,
}

/// How the three planes lie in the bytes of a picture.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Layout([Place; 3]);

impl Layout {
    /// From the description that codecs give (`MediaImage2` of Android): numbers of 32 bits, six
    /// about the picture, then five for each plane. `None`: not 8-bit YUV 4:2:0.
    pub fn read(told: &[u8]) -> Option<Self> {
        let n = |i: usize| {
            let bytes = told.get(i * 4..i * 4 + 4)?;
            Some(u32::from_ne_bytes(bytes.try_into().ok()?) as usize)
        };
        const YUV: usize = 1;
        if (n(0)?, n(1)?, n(4)?, n(5)?) != (YUV, 3, 8, 8) {
            return None;
        }
        let place = |plane: usize| {
            let at = 6 + plane * 5;
            let less = if plane == 0 { 1 } else { 2 };
            ((n(at + 3)?, n(at + 4)?) == (less, less)).then_some(Place {
                from: n(at)?,
                step: n(at + 1)?,
                row: n(at + 2)?,
            })
        };
        Some(Self([place(0)?, place(1)?, place(2)?]))
    }

    pub fn planes<'a>(&self, picture: &'a [u8]) -> Option<[Plane<'a>; 3]> {
        let plane = |p: Place| {
            Some(Plane {
                data: picture.get(p.from..)?,
                row: p.row,
                step: p.step,
            })
        };
        let [y, u, v] = self.0;
        Some([plane(y)?, plane(u)?, plane(v)?])
    }
}

/// A picture in packed BGRA; `None` if the planes are shorter than they should be.
pub fn bgra([y, u, v]: &[Plane; 3], (width, height): (usize, usize)) -> Option<Vec<u8>> {
    if y.step == 0 || u.step == 0 || v.step == 0 {
        return None;
    }
    let mut out = Vec::with_capacity(width * height * 4);
    for line in 0..height {
        let half =
            |p: &Plane| -> Option<Vec<u8>> { Some(p.line(line / 2, width.div_ceil(2))?.collect()) };
        let (us, vs) = (half(u)?, half(v)?);
        for (x, l) in y.line(line, width)?.enumerate() {
            let [r, g, b] = rgb(l, us[x / 2], vs[x / 2]);
            out.extend_from_slice(&[b, g, r, 255]);
        }
    }
    Some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn planes_with_gaps_become_a_picture() {
        // 4×2 in rows of 6; the colours lie in turns in one row: grey on the left, red on the right.
        let light = [16, 235, 81, 81, 0, 0, 235, 16, 81, 81];
        let colours = [128, 128, 90, 240];
        let plane = |data, row, step| Plane { data, row, step };
        let planes = [
            plane(&light, 6, 1),
            plane(&colours, 4, 2),
            plane(&colours[1..], 4, 2),
        ];
        let out = bgra(&planes, (4, 2)).expect("picture");
        let px = |x: usize, y: usize| &out[(y * 4 + x) * 4..][..4];
        assert_eq!(px(0, 0), [0, 0, 0, 255]);
        assert_eq!(px(1, 0), [255, 255, 255, 255]);
        assert_eq!(px(0, 1), px(1, 0));
        assert!(px(3, 1)[2] > 250 && px(3, 1)[0] < 5 && px(3, 1)[1] < 5);
        assert!(bgra(&planes, (4, 4)).is_none(), "too short");
    }

    /// The description of a picture of 4×2 in rows of 6, the colours in turns in one row.
    fn told(bits: u32) -> Vec<u8> {
        let picture = [1, 3, 4, 2, bits, 8];
        let planes = [[0, 1, 6, 1, 1], [12, 2, 6, 2, 2], [13, 2, 6, 2, 2], [0; 5]];
        let all = picture.into_iter().chain(planes.into_iter().flatten());
        all.flat_map(u32::to_ne_bytes).collect()
    }

    #[test]
    fn a_picture_is_read_by_the_description_of_the_codec() {
        let layout = Layout::read(&told(8)).expect("layout");
        let picture = [
            16, 235, 81, 81, 0, 0, 235, 16, 81, 81, 0, 0, 128, 128, 90, 240,
        ];
        let out = bgra(&layout.planes(&picture).expect("planes"), (4, 2)).expect("picture");
        assert_eq!(out[..8], [0, 0, 0, 255, 255, 255, 255, 255]);
        assert!(out[14] > 250 && out[12] < 5 && out[13] < 5, "red");
        assert!(layout.planes(&picture[..10]).is_none(), "too short");
        assert!(Layout::read(&told(10)).is_none(), "10 bits");
        assert!(Layout::read(&told(8)[..40]).is_none(), "half a description");
    }
}
