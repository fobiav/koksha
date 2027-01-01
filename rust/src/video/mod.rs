//! Video inside the app: frames of a clip for viewing ([`Player`]: Media Foundation on Windows, the
//! codecs of the system on Android) and stickers prepared for showing at the size they are seen ([`sticker_view`],
//! everywhere): Telegram video stickers become animated WebP, large pictures are scaled down.

#[cfg(any(windows, target_os = "android", test))]
mod ahead;
#[cfg(target_os = "android")]
mod android;
mod scale;
mod webm;
#[cfg(windows)]
mod windows;
#[cfg(any(target_os = "android", test))]
mod yuv;

#[cfg(target_os = "android")]
use android::Reader;
use rusty_vp9::{DecodedFrame, Error, Vp9Decoder};
#[cfg(windows)]
use windows::Reader;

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

/// Whether this system can show any clip inside the app. Android reads only video messages: a large
/// clip goes more smoothly in the player of the system.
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

/// A point of YUV (BT.601, limited range) into red, green and blue.
fn rgb(l: u8, u: u8, v: u8) -> [u8; 3] {
    let c = |n: i32| ((n + 128) >> 8).clamp(0, 255) as u8;
    let l = 298 * (i32::from(l) - 16);
    let (u, v) = (i32::from(u) - 128, i32::from(v) - 128);
    [c(l + 409 * v), c(l - 100 * u - 208 * v), c(l + 516 * u)]
}

/// YUV 4:2:0 (as Telegram encodes) and the opacity stream (its luma, 0…255) into RGBA.
fn rgba(color: &DecodedFrame, alpha: Option<&DecodedFrame>) -> Option<Vec<u8>> {
    let (w, h) = (color.width as usize, color.height as usize);
    let part = |p: &DecodedFrame, n: usize, y: usize, len: usize| {
        let from = y * p.strides[n];
        p.planes[n].get(from..from + len).map(<[u8]>::to_vec)
    };
    let mut out = Vec::with_capacity(w * h * 4);
    for y in 0..h {
        let ys = part(color, 0, y, w)?;
        let us = part(color, 1, y / 2, w.div_ceil(2))?;
        let vs = part(color, 2, y / 2, w.div_ceil(2))?;
        // What the opacity stream does not cover is transparent.
        let opacity = match alpha {
            None => vec![255; w],
            Some(a) if y < a.height as usize => {
                let mut row = part(a, 0, y, w.min(a.width as usize))?;
                row.resize(w, 0);
                row
            }
            Some(_) => vec![0; w],
        };
        let halves = us.iter().zip(&vs).flat_map(|uv| [uv, uv]);
        for ((l, a), (u, v)) in ys.iter().zip(&opacity).zip(halves) {
            let [r, g, b] = rgb(*l, *u, *v);
            out.extend_from_slice(&[r, g, b, *a]);
        }
    }
    Some(out)
}

/// A frame of a sticker: time, width, height, RGBA.
type StickerFrame = (i64, usize, usize, Vec<u8>);

/// Frames of a video sticker (WebM, VP9 with opacity), one by one: together they take a hundred
/// megabytes. `None`: it cannot be read or `take` has refused.
fn webm_frames(
    packets: &[webm::Packet],
    take: &mut dyn FnMut(StickerFrame) -> Option<()>,
) -> Option<()> {
    let (mut color, mut alpha) = (Vp9Decoder::new(), Vp9Decoder::new());
    for p in packets {
        let c = decode(&mut color, &p.data)?;
        let a = p.alpha.as_ref().and_then(|a| decode(&mut alpha, a));
        let (w, h) = (c.width as usize, c.height as usize);
        take((p.ts, w, h, rgba(&c, a.as_ref())?))?;
    }
    Some(())
}

/// Frames of a WebP, animated or not. The library gives the time a frame ends.
fn webp_frames(
    webp: &[u8],
    max: usize,
    take: &mut dyn FnMut(StickerFrame) -> Option<()>,
) -> Option<()> {
    let d = webp_animation::Decoder::new(webp).ok()?;
    let (w, h) = d.dimensions();
    let mut start = 0;
    for f in d.into_iter().take(max) {
        let at = std::mem::replace(&mut start, i64::from(f.timestamp()));
        take((at, w as usize, h as usize, f.data().to_vec()))?;
    }
    Some(())
}

/// Whether a file is a video sticker that can be shown.
pub fn is_video_sticker(webm: &[u8]) -> bool {
    let packets = webm::packets(webm);
    let first = packets.get(..1);
    first.is_some_and(|first| webm_frames(first, &mut |_| Some(())).is_some())
}

/// Losses that cannot be seen; without any, a moving sticker takes several times longer.
const MOVING_QUALITY: f32 = 95.0;

/// A sticker (WebM or WebP) scaled down to fit `size`×`size` pixels: WebP. `still`: only its first
/// frame. `None` if the file cannot be read.
pub fn sticker_view(file: &[u8], size: u32, still: bool) -> Option<Vec<u8>> {
    let max = if still { 1 } else { FRAMES_MAX };
    let picture = file.starts_with(b"RIFF");
    let mut packets = if picture {
        Vec::new()
    } else {
        webm::packets(file)
    };
    packets.truncate(max);
    // An animated WebP says so in its header.
    let moving = !still && (packets.len() > 1 || (picture && file.get(12..16) == Some(b"VP8X")));
    let mut scale: Option<scale::Down> = None;
    let mut out: Option<Animation> = None;
    let mut take = |(ts, w, h, px): StickerFrame| {
        let scale = scale.get_or_insert_with(|| {
            let k = (size.max(1) as f32 / w.max(h) as f32).min(1.0);
            let side = |v: usize| ((v as f32 * k).round() as usize).max(1);
            scale::Down::new((w, h), (side(w), side(h)))
        });
        if scale.from != (w, h) {
            return Some(());
        }
        if out.is_none() {
            out = Some(Animation::new(scale.to, moving.then_some(MOVING_QUALITY))?);
        }
        let out = out.as_mut()?;
        if scale.from == scale.to {
            out.add(ts, &px)
        } else {
            out.add(ts, &scale.run(&px))
        }
    };
    if picture {
        webp_frames(file, max, &mut take)?;
    } else {
        webm_frames(&packets, &mut take)?;
    }
    out?.finish()
}

/// A picture for a sticker (RGBA) → WebP with opacity up to 512 KB.
pub fn picture_webp(width: u32, height: u32, rgba: Vec<u8>) -> Option<Vec<u8>> {
    let (w, h) = (width as usize, height as usize);
    if w == 0 || h == 0 || rgba.len() != w * h * 4 {
        return None;
    }
    [92.0, 75.0, 50.0, 20.0]
        .into_iter()
        .filter_map(|quality| {
            let mut out = Animation::new((w, h), Some(quality))?;
            out.add(0, &rgba)?;
            out.finish()
        })
        .find(|webp| webp.len() as u64 <= crate::client::stickers::STICKER_MAX_BYTES)
}

/// Frames → WebP; without `quality`, no losses.
struct Animation {
    encoder: webp_animation::Encoder,
    /// Times of the first and the last frame, ms.
    ends: Option<(i64, i64)>,
    /// When the last frame starts in the file.
    last: i32,
    frames: i64,
}

impl Animation {
    fn new((w, h): (usize, usize), quality: Option<f32>) -> Option<Self> {
        use webp_animation::{
            Encoder, EncoderOptions, EncodingConfig, EncodingType, LossyEncodingConfig,
        };
        let config = EncodingConfig {
            encoding_type: match quality {
                Some(_) => EncodingType::Lossy(LossyEncodingConfig::default()),
                None => EncodingType::Lossless,
            },
            // For a lossless one it is how hard to compress.
            quality: quality.unwrap_or(20.0),
            method: match quality {
                Some(q) if q < MOVING_QUALITY => 3,
                _ => 0,
            },
        };
        let options = EncoderOptions {
            encoding_config: Some(config),
            ..Default::default()
        };
        Some(Self {
            encoder: Encoder::new_with_options((w as u32, h as u32), options).ok()?,
            ends: None,
            last: -1,
            frames: 0,
        })
    }

    fn add(&mut self, ts: i64, rgba: &[u8]) -> Option<()> {
        let first = self.ends.map_or(ts, |(first, _)| first);
        let at = i32::try_from(ts - first).ok()?.max(self.last + 1);
        self.encoder.add_frame(rgba, at).ok()?;
        self.ends = Some((first, ts));
        self.last = at;
        self.frames += 1;
        Some(())
    }

    fn finish(self) -> Option<Vec<u8>> {
        let (first, last) = self.ends?;
        let end = last - first;
        let step = end / (self.frames.max(2) - 1);
        let end = i32::try_from(end + step.max(33)).ok()?.max(self.last + 1);
        Some(self.encoder.finalize(end).ok()?.to_vec())
    }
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
    #[cfg(any(windows, target_os = "android"))]
    inner: ahead::Ahead,
    #[cfg(not(any(windows, target_os = "android")))]
    never: std::convert::Infallible,
}

impl Player {
    /// Open a file; a picture larger than `max_width`×`max_height` is scaled down.
    pub fn open(path: &str, max_width: u32, max_height: u32) -> Option<Self> {
        #[cfg(any(windows, target_os = "android"))]
        {
            let path = path.to_owned();
            ahead::Ahead::start(move || Reader::open(&path, max_width, max_height))
                .map(|inner| Self { inner })
        }
        #[cfg(not(any(windows, target_os = "android")))]
        {
            let _ = (path, max_width, max_height);
            None
        }
    }

    pub fn info(&self) -> Info {
        #[cfg(any(windows, target_os = "android"))]
        {
            self.inner.info()
        }
        #[cfg(not(any(windows, target_os = "android")))]
        {
            match self.never {}
        }
    }

    /// The next frame not earlier than `from_ms` (skipped ones are not copied); `None` if the clip
    /// ended or was rewound.
    pub fn next(&self, from_ms: i64) -> Option<Frame> {
        #[cfg(any(windows, target_os = "android"))]
        {
            self.inner.next(from_ms)
        }
        #[cfg(not(any(windows, target_os = "android")))]
        {
            let _ = from_ms;
            match self.never {}
        }
    }

    pub fn seek(&self, ms: i64) {
        #[cfg(any(windows, target_os = "android"))]
        self.inner.seek(ms);
        #[cfg(not(any(windows, target_os = "android")))]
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
        let webp = sticker_view(&webm::tests::file(&list), 512, false).expect("webp");
        let d = webp_animation::Decoder::new(&webp).expect("decoder");
        assert_eq!(d.dimensions(), (64, 64));
        let first = d.into_iter().next().expect("frame");
        let px = |x: usize| &first.data()[(32 * 64 + x) * 4..][..4];
        assert!(px(8)[3] < 10, "transparent on the left: {:?}", px(8));
        assert!(px(56)[3] > 245 && px(56)[0] > 240, "{:?}", px(56));
        assert!(is_video_sticker(&webm::tests::file(&list)));
        assert!(sticker_view(b"garbage", 512, false).is_none() && !is_video_sticker(b"garbage"));

        // Smaller, from WebP: the same number of frames and their time.
        let changing: Vec<webm::Packet> = [40, 120, 235]
            .iter()
            .enumerate()
            .map(|(i, l)| webm::Packet {
                data: stream(*l, 90, 1).remove(0),
                alpha: None,
                ts: i as i64 * 33,
            })
            .collect();
        let webp = sticker_view(&webm::tests::file(&changing), 512, false).expect("webp");
        let small = sticker_view(&webp, 16, false).expect("small");
        let ends = |webp: &[u8]| -> Vec<i32> {
            webp_animation::Decoder::new(webp)
                .expect("decoder")
                .into_iter()
                .map(|f| f.timestamp())
                .collect()
        };
        let d = webp_animation::Decoder::new(&small).expect("decoder");
        assert_eq!(d.dimensions(), (16, 16));
        assert_eq!(ends(&webp), [33, 66, 99]);
        assert_eq!(ends(&small), ends(&webp));
        let still = sticker_view(&webm::tests::file(&changing), 16, true).expect("still");
        assert_eq!(ends(&still).len(), 1);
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
