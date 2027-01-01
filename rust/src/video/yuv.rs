//! Pictures as Android gives them: YUV 4:2:0 in three planes, whose points may lie apart.

use super::rgb;

pub struct Plane<'a> {
    pub data: &'a [u8],
    /// Bytes from a row to the next one.
    pub row: usize,
    /// Bytes from a point to the next one.
    pub step: usize,
}

impl Plane<'_> {
    fn line(&self, y: usize, from: usize, points: usize) -> Option<impl Iterator<Item = u8>> {
        let start = y * self.row + from * self.step;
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

/// The part of a picture from (`left`, `top`) in packed BGRA; `None` if the planes are shorter than
/// they should be. The corner is even: a colour is one for two by two points.
pub fn bgra(
    [y, u, v]: &[Plane; 3],
    (left, top): (usize, usize),
    (width, height): (usize, usize),
) -> Option<Vec<u8>> {
    if y.step == 0 || u.step == 0 || v.step == 0 {
        return None;
    }
    let mut out = Vec::with_capacity(width * height * 4);
    for line in top..top + height {
        let half = |p: &Plane| -> Option<Vec<u8>> {
            Some(p.line(line / 2, left / 2, width.div_ceil(2))?.collect())
        };
        let (us, vs) = (half(u)?, half(v)?);
        for (x, l) in y.line(line, left, width)?.enumerate() {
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
        let out = bgra(&planes, (0, 0), (4, 2)).expect("picture");
        let px = |x: usize, y: usize| &out[(y * 4 + x) * 4..][..4];
        assert_eq!(px(0, 0), [0, 0, 0, 255]);
        assert_eq!(px(1, 0), [255, 255, 255, 255]);
        assert_eq!(px(0, 1), px(1, 0));
        assert!(px(3, 1)[2] > 250 && px(3, 1)[0] < 5 && px(3, 1)[1] < 5);
        assert_eq!(bgra(&planes, (2, 0), (2, 2)).expect("part")[..4], *px(2, 0));
        assert!(bgra(&planes, (0, 0), (4, 4)).is_none(), "too short");
    }
}
