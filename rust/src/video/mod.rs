//! Video inside the app: frames of a clip for viewing ([`Player`], Windows only so far, Media
//! Foundation) and Telegram video stickers, re-encoded once into animated WebP ([`sticker_webp`],
//! everywhere).

#[cfg(any(windows, test))]
mod ahead;
mod webm;
#[cfg(windows)]
mod windows;

use rusty_vp9::{DecodedFrame, Error, Vp9Decoder};

/// A sticker never has more frames (3 seconds, 60 frames a second).
const FRAMES_MAX: usize = 180;

/// A clip frame: BGRA, rows from top to bottom.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Frame {
    pub width: u32,
    pub height: u32,
    /// When to show it, ms from the start.
    pub ts: i64,
    pub bgra: Vec<u8>,
}

/// Information about a clip.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Info {
    pub width: u32,
    pub height: u32,
    pub duration_ms: i64,
}

/// Whether this system can show video inside the app.
pub fn supported() -> bool {
    cfg!(windows)
}

fn decode(d: &mut Vp9Decoder, data: &[u8]) -> Option<DecodedFrame> {
    d.push(data, None).ok()?;
    let mut last = None;
    loop {
        match d.next_frame() {
            Ok(f) if f.bit_depth == 8 && (f.subsampling_x, f.subsampling_y) == (1, 1) => {
                last = Some(f);
            }
            Ok(_) => return None,
            Err(Error::Again) => return last,
            Err(_) => return None,
        }
    }
}

/// YUV 4:2:0 (BT.601, limited range, as Telegram encodes) and the opacity stream (its luma, 0…255)
/// into RGBA.
fn rgba(color: &DecodedFrame, alpha: Option<&DecodedFrame>) -> Option<Vec<u8>> {
    let (w, h) = (color.width as usize, color.height as usize);
    let mut out = vec![0u8; w * h * 4];
    for y in 0..h {
        let ys = color.planes[0].get(y * color.strides[0]..)?;
        let us = color.planes[1].get(y / 2 * color.strides[1]..)?;
        let vs = color.planes[2].get(y / 2 * color.strides[2]..)?;
        let al = match alpha {
            Some(a) if y < a.height as usize => a.planes[0].get(y * a.strides[0]..),
            _ => None,
        };
        for x in 0..w {
            let l = 298 * (i32::from(*ys.get(x)?) - 16);
            let (u, v) = (
                i32::from(*us.get(x / 2)?) - 128,
                i32::from(*vs.get(x / 2)?) - 128,
            );
            let c = |n: i32| ((n + 128) >> 8).clamp(0, 255) as u8;
            let a = match (alpha, al) {
                (None, _) => 255,
                (Some(p), Some(row)) if x < p.width as usize => *row.get(x)?,
                _ => 0,
            };
            out[(y * w + x) * 4..][..4].copy_from_slice(&[
                c(l + 409 * v),
                c(l - 100 * u - 208 * v),
                c(l + 516 * u),
                a,
            ]);
        }
    }
    Some(out)
}

/// A video sticker (WebM, VP9 with opacity) → animated WebP up to 512 KB. `None` if the file cannot
/// be read.
pub fn sticker_webp(webm: &[u8]) -> Option<Vec<u8>> {
    let packets = webm::packets(webm);
    let (mut color, mut alpha) = (Vp9Decoder::new(), Vp9Decoder::new());
    let mut frames: Vec<(i64, usize, usize, Vec<u8>)> = Vec::new();
    for p in packets.iter().take(FRAMES_MAX) {
        let c = decode(&mut color, &p.data)?;
        let a = p.alpha.as_ref().and_then(|a| decode(&mut alpha, a));
        frames.push((
            p.ts,
            c.width as usize,
            c.height as usize,
            rgba(&c, a.as_ref())?,
        ));
    }
    // Did not fit: lower quality, then half the frames.
    for (quality, step) in [(75.0, 1), (45.0, 1), (45.0, 2), (20.0, 3)] {
        let webp = encode(&frames, quality, step)?;
        if webp.len() as u64 <= crate::client::stickers::STICKER_MAX_BYTES {
            return Some(webp);
        }
    }
    None
}

/// A picture for a sticker (RGBA) → WebP with opacity up to 512 KB.
pub fn picture_webp(width: u32, height: u32, rgba: Vec<u8>) -> Option<Vec<u8>> {
    let (w, h) = (width as usize, height as usize);
    if w == 0 || h == 0 || rgba.len() != w * h * 4 {
        return None;
    }
    let frames = [(0, w, h, rgba)];
    [92.0, 75.0, 50.0, 20.0]
        .into_iter()
        .filter_map(|quality| encode(&frames, quality, 1))
        .find(|webp| webp.len() as u64 <= crate::client::stickers::STICKER_MAX_BYTES)
}

fn encode(frames: &[(i64, usize, usize, Vec<u8>)], quality: f32, step: usize) -> Option<Vec<u8>> {
    use webp_animation::{
        Encoder, EncoderOptions, EncodingConfig, EncodingType, LossyEncodingConfig,
    };
    let (first, w, h, _) = frames.first()?;
    let config = EncodingConfig {
        encoding_type: EncodingType::Lossy(LossyEncodingConfig::default()),
        quality,
        method: 3,
    };
    let mut enc = Encoder::new_with_options(
        (*w as u32, *h as u32),
        EncoderOptions {
            encoding_config: Some(config),
            ..Default::default()
        },
    )
    .ok()?;
    let mut last = -1;
    for (ts, fw, fh, rgba) in frames.iter().step_by(step) {
        if (fw, fh) != (w, h) {
            continue;
        }
        let at = i32::try_from(ts - first).ok()?.max(last + 1);
        enc.add_frame(rgba, at).ok()?;
        last = at;
    }
    let end = frames.last().map_or(0, |f| f.0 - first);
    let step_ms = end / (frames.len().max(2) as i64 - 1);
    let end = i32::try_from(end + step_ms.max(33)).ok()?.max(last + 1);
    Some(enc.finalize(end).ok()?.to_vec())
}

/// The sound of a clip into its own file (`.m4a`), without recompressing when it is AAC already.
/// `false`: no sound or it cannot be read.
pub fn sound(path: &str, to: &str) -> bool {
    #[cfg(windows)]
    {
        // Under another name until it is whole.
        let part = format!("{to}.part.m4a");
        let ok = windows::sound(&part, path) && std::fs::rename(&part, to).is_ok();
        if !ok {
            let _ = std::fs::remove_file(&part);
        }
        ok
    }
    #[cfg(not(windows))]
    {
        let _ = (path, to);
        false
    }
}

/// An open clip. Frames are read in order and ahead, seeking is [`Player::seek`].
pub struct Player {
    #[cfg(windows)]
    inner: ahead::Ahead,
    #[cfg(not(windows))]
    never: std::convert::Infallible,
}

impl Player {
    /// Open a file; a picture larger than `max_width`×`max_height` is scaled down.
    pub fn open(path: &str, max_width: u32, max_height: u32) -> Option<Self> {
        #[cfg(windows)]
        {
            let path = path.to_owned();
            ahead::Ahead::start(move || windows::Reader::open(&path, max_width, max_height))
                .map(|inner| Self { inner })
        }
        #[cfg(not(windows))]
        {
            let _ = (path, max_width, max_height);
            None
        }
    }

    pub fn info(&self) -> Info {
        #[cfg(windows)]
        {
            self.inner.info()
        }
        #[cfg(not(windows))]
        {
            match self.never {}
        }
    }

    /// The next frame not earlier than `from_ms` (skipped ones are not copied); `None` if the clip
    /// ended or was rewound.
    pub fn next(&self, from_ms: i64) -> Option<Frame> {
        #[cfg(windows)]
        {
            self.inner.next(from_ms)
        }
        #[cfg(not(windows))]
        {
            let _ = from_ms;
            match self.never {}
        }
    }

    pub fn seek(&self, ms: i64) {
        #[cfg(windows)]
        self.inner.seek(ms);
        #[cfg(not(windows))]
        {
            let _ = ms;
            match self.never {}
        }
    }
}

#[cfg(test)]
mod tests {
    use rusty_vp9::{Vp9Encoder, Vp9EncoderConfig};

    use super::*;

    /// A stream of equal frames: the luma differs on the left and right.
    fn stream(left: u8, right: u8, frames: usize) -> Vec<Vec<u8>> {
        let mut enc = Vp9Encoder::default();
        enc.configure(&Vp9EncoderConfig {
            crf: Some(10),
            speed: Some(6),
            ..Default::default()
        })
        .expect("settings");
        let y: Vec<u8> = (0..64 * 64)
            .map(|i| if i % 64 < 32 { left } else { right })
            .collect();
        let c = vec![128u8; 32 * 32];
        let mut out = Vec::new();
        for _ in 0..frames {
            enc.push_frame([&y, &c, &c], [64, 32, 32], 64, 64)
                .expect("frame");
        }
        enc.flush();
        while let Ok(p) = enc.next_packet() {
            out.push(p.data);
        }
        out
    }

    #[test]
    fn video_sticker_becomes_animated_webp_with_transparency() {
        let color = stream(235, 235, 3);
        let alpha = stream(0, 255, 3);
        let list: Vec<webm::Packet> = color
            .into_iter()
            .zip(alpha)
            .enumerate()
            .map(|(i, (data, a))| webm::Packet {
                data,
                alpha: Some(a),
                ts: i as i64 * 33,
            })
            .collect();
        let webp = sticker_webp(&webm::tests::file(&list)).expect("webp");
        let d = webp_animation::Decoder::new(&webp).expect("decoder");
        assert_eq!(d.dimensions(), (64, 64));
        let first = d.into_iter().next().expect("frame");
        let px = |x: usize| &first.data()[(32 * 64 + x) * 4..][..4];
        assert!(px(8)[3] < 10, "transparent on the left: {:?}", px(8));
        assert!(px(56)[3] > 245 && px(56)[0] > 240, "{:?}", px(56));
        assert!(sticker_webp(b"garbage").is_none());
    }

    #[test]
    fn picture_becomes_webp() {
        let noise: Vec<u8> = (0..512u32 * 512 * 4)
            .map(|i| (i.wrapping_mul(2_654_435_761) >> 24) as u8)
            .collect();
        let webp = picture_webp(512, 512, noise).expect("webp");
        assert!(webp.len() as u64 <= crate::client::stickers::STICKER_MAX_BYTES);
        assert!(picture_webp(2, 2, vec![0; 3]).is_none());
    }
}
