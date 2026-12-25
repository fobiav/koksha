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

/// Written out by hand: this way the compiler makes one instruction of it.
#[inline(always)]
fn add(sum: [f32; 4], v: [f32; 4], k: f32) -> [f32; 4] {
    [
        sum[0] + v[0] * k,
        sum[1] + v[1] * k,
        sum[2] + v[2] * k,
        sum[3] + v[3] * k,
    ]
}

/// RGBA of the size `from` → `to` (not larger than the source), for many pictures in a row.
pub struct Down {
    pub from: (usize, usize),
    pub to: (usize, usize),
    columns: Vec<(usize, Vec<f32>)>,
    rows: Vec<(usize, Vec<f32>)>,
}

impl Down {
    pub fn new(from: (usize, usize), to: (usize, usize)) -> Self {
        Self {
            from,
            to,
            columns: weights(from.0, to.0),
            rows: weights(from.1, to.1),
        }
    }

    pub fn run(&self, rgba: &[u8]) -> Vec<u8> {
        let ((w, h), (tw, th)) = (self.from, self.to);
        // Colour is weighted by opacity, otherwise the edges take the colour of transparent pixels.
        let mut row = vec![[0f32; 4]; w];
        let mut mid = vec![[0f32; 4]; tw * h];
        for (src, out) in rgba.chunks_exact(w * 4).zip(mid.chunks_exact_mut(tw)) {
            let mut seen = 0;
            for (px, v) in src.as_chunks::<4>().0.iter().zip(&mut row) {
                seen |= px[3];
                let a = f32::from(px[3]);
                *v = [
                    f32::from(px[0]) * a,
                    f32::from(px[1]) * a,
                    f32::from(px[2]) * a,
                    a,
                ];
            }
            // An empty row stays empty.
            if seen == 0 {
                continue;
            }
            for (out, (first, ws)) in out.iter_mut().zip(&self.columns) {
                let mut sum = [0f32; 4];
                for (v, k) in row[*first..].iter().zip(ws) {
                    sum = add(sum, *v, *k);
                }
                *out = sum;
            }
        }
        let mut out = vec![0u8; tw * th * 4];
        let mut line = vec![[0f32; 4]; tw];
        for (out, (first, ws)) in out.chunks_exact_mut(tw * 4).zip(&self.rows) {
            line.fill([0.0; 4]);
            for (row, k) in mid.chunks_exact(tw).skip(*first).zip(ws) {
                for (l, v) in line.iter_mut().zip(row) {
                    *l = add(*l, *v, *k);
                }
            }
            for (px, l) in out.as_chunks_mut::<4>().0.iter_mut().zip(&line) {
                if l[3] >= 0.5 {
                    let c = |v: f32| (v / l[3] + 0.5).clamp(0.0, 255.0) as u8;
                    *px = [
                        c(l[0]),
                        c(l[1]),
                        c(l[2]),
                        (l[3] + 0.5).clamp(0.0, 255.0) as u8,
                    ];
                }
            }
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::Down;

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
        let out = Down::new((64, 64), (16, 16)).run(&src);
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
