//! Shapes of cursors as the system gives them, turned into pictures: points in BGRA with the colour
//! multiplied by the opacity, and apart from them the points that invert what is under them.

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    /// Two masks of one bit, one under the other.
    Masks,
    /// Colours with opacity.
    Colour,
    /// Colours; the opacity says whether to put the point or to invert with it.
    Masked,
}

pub struct Shape {
    pub size: (u32, u32),
    pub usual: Vec<u8>,
    pub inverting: Option<Vec<u8>>,
}

/// `height` and `row` are what the system says about `bytes`; `None`: they do not agree.
pub fn shape(kind: Kind, width: u32, height: u32, row: usize, bytes: &[u8]) -> Option<Shape> {
    let height = if kind == Kind::Masks {
        height / 2
    } else {
        height
    };
    let (w, h) = (width as usize, height as usize);
    let (line, lines) = match kind {
        Kind::Masks => (w.div_ceil(8), h * 2),
        _ => (w * 4, h),
    };
    if w == 0 || h == 0 || row < line || bytes.len() < row * (lines - 1) + line {
        return None;
    }
    let mut usual = Vec::with_capacity(w * h * 4);
    let mut inverting = Vec::with_capacity(w * h * 4);
    const NOTHING: [u8; 4] = [0; 4];
    for y in 0..h {
        for x in 0..w {
            let (put, invert) = match kind {
                Kind::Masks => {
                    let bit = |y: usize| bytes[y * row + x / 8] >> (7 - x % 8) & 1 == 1;
                    match (bit(y), bit(y + h)) {
                        (false, false) => ([0, 0, 0, 255], NOTHING),
                        (false, true) => ([255; 4], NOTHING),
                        (true, false) => (NOTHING, NOTHING),
                        (true, true) => (NOTHING, [255; 4]),
                    }
                }
                _ => {
                    let at = y * row + x * 4;
                    let [b, g, r, a] = [bytes[at], bytes[at + 1], bytes[at + 2], bytes[at + 3]];
                    if kind == Kind::Colour {
                        let part = |c: u8| ((u16::from(c) * u16::from(a) + 127) / 255) as u8;
                        ([part(b), part(g), part(r), a], NOTHING)
                    } else if a == 0 {
                        ([b, g, r, 255], NOTHING)
                    } else if [b, g, r] == [0; 3] {
                        (NOTHING, NOTHING)
                    } else {
                        (NOTHING, [b, g, r, 255])
                    }
                }
            };
            usual.extend(put);
            inverting.extend(invert);
        }
    }
    let inverts = inverting.iter().any(|&v| v != 0);
    Some(Shape {
        size: (width, height),
        usual,
        inverting: inverts.then_some(inverting),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn masks_give_black_white_nothing_and_inverted() {
        // Points: black, white, nothing, inverted.
        let s = shape(Kind::Masks, 4, 2, 1, &[0b0011_0000, 0b0101_0000]).expect("a shape");
        assert_eq!(s.size, (4, 1));
        assert_eq!(s.usual, [[0, 0, 0, 255], [255; 4], [0; 4], [0; 4]].concat());
        assert_eq!(
            s.inverting.expect("a shape"),
            [[0; 4], [0; 4], [0; 4], [255; 4]].concat()
        );
    }

    #[test]
    fn colours_are_multiplied_by_the_opacity() {
        let s = shape(
            Kind::Colour,
            1,
            2,
            8,
            &[200, 100, 50, 255, 9, 9, 9, 9, 200, 100, 50, 0],
        )
        .expect("a shape");
        assert_eq!(s.usual, [200, 100, 50, 255, 0, 0, 0, 0]);
        assert!(s.inverting.is_none());
        assert!(shape(Kind::Colour, 2, 2, 8, &[0; 8]).is_none());
    }
}
