//! The small picture of an own stream for the one who shares it. It is made while the computer is
//! busy with the stream itself, so it costs as much as its own points, whatever the screen is.

use super::{Preview, Ready};

/// `from` not wider than `width`: each point is the mean of four points of the place it stands for.
pub fn small(from: &Ready, width: u32) -> Preview {
    let step = from.width.div_ceil(width.max(1) as usize).max(1);
    let (w, h) = (from.width / step, from.height / step);
    let (near, far) = (step / 4, step * 3 / 4);
    let (light, colours) = from.bytes.split_at(from.row * from.height);
    let mut rgba = vec![0; w * h * 4];
    for (y, line) in rgba.chunks_exact_mut(w.max(1) * 4).enumerate() {
        let y = y * step;
        let upper = &light[(y + near) * from.row..][..from.width];
        let lower = &light[(y + far) * from.row..][..from.width];
        let (blue, red) = colours[y / 2 * from.row..][..from.width].split_at(from.width / 2);
        for (x, point) in line.as_chunks_mut::<4>().0.iter_mut().enumerate() {
            let x = x * step;
            let sum: i32 = [
                upper[x + near],
                upper[x + far],
                lower[x + near],
                lower[x + far],
            ]
            .map(i32::from)
            .iter()
            .sum();
            let l = 298 * (sum - 64) / 4 + 128;
            let u = i32::from(blue[x / 2]) - 128;
            let v = i32::from(red[x / 2]) - 128;
            let byte = |c: i32| (c >> 8).clamp(0, 255) as u8;
            *point = [
                byte(l + 409 * v),
                byte(l - 100 * u - 208 * v),
                byte(l + 516 * u),
                255,
            ];
        }
    }
    Preview {
        width: w as u32,
        height: h as u32,
        rgba,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// One colour, in rows longer than the picture.
    fn plain(width: usize, height: usize, (y, u, v): (u8, u8, u8)) -> Vec<u8> {
        let row = width + 32;
        let mut bytes = vec![y; row * height];
        for _ in 0..height / 2 {
            bytes.extend(vec![u; width / 2]);
            bytes.extend(vec![v; width / 2]);
            bytes.extend([0; 32]);
        }
        bytes
    }

    #[test]
    fn colours_stay_at_any_size() {
        for (yuv, rgb) in [
            ((235, 128, 128), [255, 255, 255]),
            ((16, 128, 128), [0, 0, 0]),
            ((81, 90, 240), [255, 0, 0]),
        ] {
            let bytes = plain(1280, 720, yuv);
            let from = Ready {
                width: 1280,
                height: 720,
                row: 1312,
                bytes: &bytes,
            };
            for (width, seen) in [(2000, 1280), (700, 640), (400, 320)] {
                let p = small(&from, width);
                assert_eq!((p.width, p.height), (seen, seen * 9 / 16));
                assert_eq!(p.rgba.len() as u32, p.width * p.height * 4);
                for (got, want) in p.rgba[p.rgba.len() - 4..].iter().zip(rgb) {
                    assert!(got.abs_diff(want) < 4, "{yuv:?} at {width}");
                }
            }
        }
    }
}
