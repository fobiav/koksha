//! Scaling a picture down without losing sharpness (Lanczos): graphics libraries blur a picture
//! that is shown several times smaller than it is.

use std::f32::consts::PI;

const LOBES: f32 = 3.0;

fn lanczos(x: f32) -> f32 {
    if x.abs() < 1e-6 {
        return 1.0;
    }
    if x.abs() >= LOBES {
        return 0.0;
    }
    let p = PI * x;
    LOBES * p.sin() * (p / LOBES).sin() / (p * p)
}

/// For every pixel of the result: the first pixel of the source and the weights from it on.
fn weights(from: usize, to: usize) -> Vec<(usize, Vec<f32>)> {
    let ratio = from as f32 / to as f32;
    let reach = LOBES * ratio;
    (0..to)
        .map(|i| {
            let center = (i as f32 + 0.5) * ratio;
            let first = (center - reach).floor().max(0.0) as usize;
            let last = ((center + reach).ceil() as usize).min(from);
            let mut w: Vec<f32> = (first..last)
                .map(|x| lanczos((x as f32 + 0.5 - center) / ratio))
                .collect();
            let sum: f32 = w.iter().sum();
            w.iter_mut().for_each(|v| *v /= sum);
            (first, w)
        })
        .collect()
}

/// RGBA `w`×`h` → `tw`×`th` (not larger than the source).
pub fn down(rgba: &[u8], w: usize, h: usize, tw: usize, th: usize) -> Vec<u8> {
    // Colour is weighted by opacity, otherwise the edges take the colour of transparent pixels.
    let columns = weights(w, tw);
    let mut mid = vec![0f32; tw * h * 4];
    for y in 0..h {
        let row = &rgba[y * w * 4..][..w * 4];
        for (x, (first, ws)) in columns.iter().enumerate() {
            let out = &mut mid[(y * tw + x) * 4..][..4];
            for (px, k) in row[first * 4..].as_chunks::<4>().0.iter().zip(ws) {
                let a = f32::from(px[3]) * k;
                out[0] += f32::from(px[0]) * a;
                out[1] += f32::from(px[1]) * a;
                out[2] += f32::from(px[2]) * a;
                out[3] += a;
            }
        }
    }
    let mut out = vec![0u8; tw * th * 4];
    let mut line = vec![0f32; tw * 4];
    for (y, (first, ws)) in weights(h, th).iter().enumerate() {
        line.fill(0.0);
        for (i, k) in ws.iter().enumerate() {
            let row = &mid[(first + i) * tw * 4..][..tw * 4];
            for (l, v) in line.iter_mut().zip(row) {
                *l += v * k;
            }
        }
        for (px, l) in out[y * tw * 4..]
            .as_chunks_mut::<4>()
            .0
            .iter_mut()
            .zip(line.as_chunks::<4>().0)
        {
            if l[3] >= 0.5 {
                let c = |v: f32| (v / l[3]).round().clamp(0.0, 255.0) as u8;
                *px = [
                    c(l[0]),
                    c(l[1]),
                    c(l[2]),
                    l[3].round().clamp(0.0, 255.0) as u8,
                ];
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::down;

    #[test]
    fn edges_stay_sharp_and_keep_their_colour() {
        // Red on the left, transparent green on the right.
        let src: Vec<u8> = (0..64 * 64)
            .flat_map(|i| {
                if i % 64 < 32 {
                    [255, 0, 0, 255]
                } else {
                    [0, 255, 0, 0]
                }
            })
            .collect();
        let out = down(&src, 64, 64, 16, 16);
        let px = |x: usize| &out[(8 * 16 + x) * 4..][..4];
        assert_eq!(px(4), [255, 0, 0, 255]);
        assert_eq!(px(12)[3], 0);
        for x in 0..16 {
            assert!(px(x)[3] < 40 || (px(x)[0] > 250 && px(x)[1] < 5), "{x}");
            // At most one pixel between "is" and "is not".
            assert!(px(x)[3] < 40 || px(x)[3] > 215 || (7..=8).contains(&x));
        }
    }
}
