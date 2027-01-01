//! A square picture out of any: the middle of it, made smaller or larger.

/// `data` is BGRA, rows from top to bottom; the result has rows from bottom to top, as the encoder
/// expects.
pub fn cut(data: &[u8], width: usize, height: usize, side: usize) -> Vec<u8> {
    let from = width.min(height).max(1);
    let (left, top) = (
        (width - from.min(width)) / 2,
        (height - from.min(height)) / 2,
    );
    // Every new pixel is the average of the old ones it covers.
    let covers = |i: usize| {
        let start = i * from / side;
        start..((i + 1) * from).div_ceil(side).clamp(start + 1, from)
    };
    let columns: Vec<_> = (0..side).map(covers).collect();
    let mut out = vec![0; side * side * 4];
    for (y, row) in out.chunks_exact_mut(side * 4).rev().enumerate() {
        let rows = covers(y);
        for (pixel, columns) in row.as_chunks_mut::<4>().0.iter_mut().zip(&columns) {
            let mut sum = [0u32; 4];
            for y in rows.clone() {
                let line = ((top + y) * width + left) * 4;
                let covered = &data[line + columns.start * 4..line + columns.end * 4];
                for from in covered.as_chunks::<4>().0 {
                    for (s, v) in sum.iter_mut().zip(from) {
                        *s += u32::from(*v);
                    }
                }
            }
            let count = (rows.len() * columns.len()) as u32;
            for (to, s) in pixel.iter_mut().zip(sum) {
                *to = (s / count) as u8;
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The blue of a pixel, counted from the top left corner.
    fn blue(out: &[u8], side: usize, x: usize, y: usize) -> u8 {
        out[((side - 1 - y) * side + x) * 4]
    }

    #[test]
    fn the_middle_is_taken_and_scaled() {
        // 8×4, the blue is the column and the row: the middle is the columns from 2 to 5.
        let picture: Vec<u8> = (0..32)
            .flat_map(|i| [(i % 8 * 10 + i / 8) as u8; 4])
            .collect();
        let same = cut(&picture, 8, 4, 4);
        assert_eq!(blue(&same, 4, 0, 0), 20);
        assert_eq!(blue(&same, 4, 3, 3), 53);
        // Two by two into one.
        let half = cut(&picture, 8, 4, 2);
        assert_eq!(half.len(), 16);
        assert_eq!(blue(&half, 2, 0, 0), 25);
        assert_eq!(blue(&half, 2, 1, 1), 47);
        // A small camera is made larger, a tall one is cut too.
        assert_eq!(blue(&cut(&picture, 8, 4, 8), 8, 7, 7), 53);
        assert_eq!(blue(&cut(&picture, 4, 8, 4), 4, 0, 0), picture[2 * 4 * 4]);
    }
}
