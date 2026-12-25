//! Numbers and bytes of the video encoder: planes of a picture, pieces of H.264, the speed.

/// The start of every piece (NAL) of H.264.
const START: [u8; 4] = [0, 0, 0, 1];

const IDR: u8 = 5;
const SEI: u8 = 6;
pub const SPS: u8 = 7;
const PPS: u8 = 8;
const DELIMITER: u8 = 9;
const FILLER: u8 = 12;

/// Pieces of a frame without the start codes.
pub fn pieces(frame: &[u8]) -> impl Iterator<Item = &[u8]> {
    let mut rest = after_start(frame);
    std::iter::from_fn(move || {
        let from = rest?;
        // The next start code ends the piece.
        let end = (0..from.len().saturating_sub(2))
            .find(|i| from[*i..].starts_with(&[0, 0, 1]))
            .unwrap_or(from.len());
        rest = after_start(&from[end..]);
        let mut piece = &from[..end];
        // The rest of a four byte start code and padding.
        while let Some(shorter) = piece.strip_suffix(&[0]) {
            piece = shorter;
        }
        Some(piece)
    })
    .filter(|piece| !piece.is_empty())
}

fn after_start(bytes: &[u8]) -> Option<&[u8]> {
    let at = bytes.windows(3).position(|w| w == [0, 0, 1])?;
    Some(&bytes[at + 3..])
}

pub fn kind(piece: &[u8]) -> u8 {
    piece[0] & 0x1f
}

/// The frame as the library of calls wants it, in `out`: every piece after a full start code, no
/// padding or notes of the encoder. Parameters (`header`) are put before a key frame that has none:
/// a viewer who has just come cannot begin without them. Returns whether this is a key frame.
pub fn clean(frame: &[u8], header: &[u8], out: &mut Vec<u8>) -> bool {
    out.clear();
    let key = pieces(frame).any(|p| kind(p) == IDR);
    let has_header = pieces(frame).any(|p| kind(p) == SPS);
    let header = if key && !has_header { header } else { &[] };
    for piece in pieces(header).chain(pieces(frame)) {
        if !matches!(kind(piece), SEI | DELIMITER | FILLER) {
            out.extend_from_slice(&START);
            out.extend_from_slice(piece);
        }
    }
    key
}

/// Keeps the parameters of a frame, if it has them.
pub fn keep_header(frame: &[u8], header: &mut Vec<u8>) {
    if !pieces(frame).any(|p| kind(p) == SPS) {
        return;
    }
    header.clear();
    for piece in pieces(frame).filter(|p| matches!(kind(p), SPS | PPS)) {
        header.extend_from_slice(&START);
        header.extend_from_slice(piece);
    }
}

/// One plane of a picture: bytes and the distance between rows.
pub type Plane<'a> = (&'a [u8], usize);

/// Three planes (I420) into two (NV12): video cards take only this.
pub fn to_nv12(y: Plane, u: Plane, v: Plane, width: usize, height: usize, out: &mut [u8]) {
    let (luma, chroma) = out.split_at_mut(width * height);
    for (to, from) in luma.chunks_exact_mut(width).zip(y.0.chunks(y.1)) {
        to.copy_from_slice(&from[..width]);
    }
    let rows = u.0.chunks(u.1).zip(v.0.chunks(v.1));
    for (to, (u, v)) in chroma.chunks_exact_mut(width).zip(rows) {
        for (pair, (u, v)) in to.as_chunks_mut::<2>().0.iter_mut().zip(u.iter().zip(v)) {
            pair[0] = *u;
            pair[1] = *v;
        }
    }
}

/// What speed to ask of the encoder. It divides the speed between frames by the rate it was told at
/// the start; the real rate is often lower, and the picture would get only a part of its bytes.
pub struct Rate {
    /// Bits per second that the call allows.
    target: f64,
    /// Frames per second the encoder was told.
    nominal: f64,
    /// Frames per second in fact.
    fps: f64,
    /// Below one: the encoder gives more than it is asked for.
    correction: f64,
    since: f64,
    frames: u32,
    bytes: usize,
    /// When the last frame came out, and the usual pause between the last few.
    last: f64,
    pause: f64,
}

impl Rate {
    /// Seconds between corrections.
    const WINDOW: f64 = 0.5;

    pub fn new(target: u32, nominal: f64) -> Self {
        let nominal = nominal.clamp(1.0, 240.0);
        Self {
            target: f64::from(target),
            nominal,
            fps: nominal,
            correction: 1.0,
            since: 0.0,
            frames: 0,
            bytes: 0,
            last: 0.0,
            pause: 1.0 / nominal,
        }
    }

    pub fn set_target(&mut self, bits: u32) {
        self.target = f64::from(bits);
    }

    /// A frame of `bytes` came out at the second `now`.
    pub fn count(&mut self, now: f64, bytes: usize) {
        self.frames += 1;
        self.bytes += bytes;
        self.pause = (self.pause + (now - self.last).max(0.0)) / 2.0;
        self.last = now;
        let passed = now - self.since;
        if passed < Self::WINDOW {
            return;
        }
        self.fps = f64::from(self.frames) / passed;
        let real = self.bytes as f64 * 8.0 / passed;
        self.correction = if real > self.target * 1.1 {
            (self.correction * self.target / real).max(0.3)
        } else {
            (self.correction * 1.1).min(1.0)
        };
        (self.since, self.frames, self.bytes) = (now, 0, 0);
    }

    /// Bits per second to ask for.
    pub fn ask(&self) -> u32 {
        // When a still picture starts to move, frames come often at once, and with the pieces of the
        // rare ones they would flood the network before the window ends.
        let fps = self.fps.max(1.0 / self.pause.max(0.001));
        let slower = (self.nominal / fps).clamp(1.0, 3.0);
        (self.target * slower * self.correction).max(50_000.0) as u32
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn cleaned(frame: &[u8], header: &[u8]) -> (bool, Vec<u8>) {
        let mut out = vec![9; 3];
        let key = clean(frame, header, &mut out);
        (key, out)
    }

    #[test]
    fn a_frame_keeps_only_what_the_viewer_needs() {
        // A delimiter, parameters, a note, a key frame with a short start code, padding.
        let frame = [
            0, 0, 0, 1, 0x09, 0xf0, 0, 0, 0, 1, 0x67, 1, 2, 0, 0, 0, 1, 0x68, 3, 0, 0, 1, 0x06, 7,
            0, 0, 1, 0x65, 4, 0, 5, 0, 0, 0, 1, 0x0c, 0xff, 0xff, 0x80,
        ];
        let (key, out) = cleaned(&frame, &[0, 0, 0, 1, 0x67, 9]);
        assert!(key);
        assert_eq!(
            out,
            [
                0, 0, 0, 1, 0x67, 1, 2, 0, 0, 0, 1, 0x68, 3, 0, 0, 0, 1, 0x65, 4, 0, 5
            ]
        );
    }

    #[test]
    fn a_key_frame_without_parameters_gets_the_kept_ones() {
        let mut header = Vec::new();
        keep_header(
            &[0, 0, 1, 0x67, 1, 0, 0, 1, 0x68, 2, 0, 0, 1, 0x65, 3],
            &mut header,
        );
        assert_eq!(header, [0, 0, 0, 1, 0x67, 1, 0, 0, 0, 1, 0x68, 2]);
        keep_header(&[0, 0, 1, 0x41, 3], &mut header);
        let (key, out) = cleaned(&[0, 0, 0, 1, 0x65, 8], &header);
        assert!(key);
        assert_eq!(out, [&header[..], &[0, 0, 0, 1, 0x65, 8]].concat());
        let (key, out) = cleaned(&[0, 0, 1, 0x41, 8], &header);
        assert!(!key);
        assert_eq!(out, [0, 0, 0, 1, 0x41, 8]);
        assert_eq!(cleaned(&[], &header), (false, vec![]));
    }

    #[test]
    fn planes_are_put_together_without_the_tails_of_rows() {
        let y = [1, 2, 0, 3, 4, 0];
        let mut out = [0; 6];
        to_nv12((&y, 3), (&[5, 0], 2), (&[6, 0], 2), 2, 2, &mut out);
        assert_eq!(out, [1, 2, 3, 4, 5, 6]);
    }

    /// An encoder that divides the speed by the rate it was told, `extra` times more than asked.
    fn settle(rate: &mut Rate, fps: f64, extra: f64) -> f64 {
        let mut now = 0.0;
        let mut sent = 0.0;
        for i in 0..(fps * 20.0) as usize {
            now += 1.0 / fps;
            let bytes = f64::from(rate.ask()) * extra / 60.0 / 8.0;
            rate.count(now, bytes as usize);
            if i as f64 >= fps * 10.0 {
                sent += bytes * 8.0;
            }
        }
        sent / 10.0
    }

    #[test]
    fn the_speed_is_the_same_at_any_rate_of_frames() {
        for fps in [60.0, 30.0, 25.0] {
            let sent = settle(&mut Rate::new(8_000_000, 60.0), fps, 1.0);
            assert!((7.2e6..8.9e6).contains(&sent), "{fps}: {sent}");
        }
    }

    #[test]
    fn an_encoder_that_gives_too_much_is_asked_for_less() {
        let sent = settle(&mut Rate::new(8_000_000, 60.0), 30.0, 2.0);
        assert!(sent < 9.6e6, "{sent}");
    }

    #[test]
    fn a_still_picture_that_starts_to_move_does_not_flood_the_network() {
        let mut rate = Rate::new(8_000_000, 60.0);
        let mut now = 0.0;
        for _ in 0..30 {
            now += 0.2;
            rate.count(now, rate.ask() as usize / 60 / 8);
        }
        let mut sent = 0.0;
        for _ in 0..30 {
            now += 1.0 / 60.0;
            let bytes = rate.ask() as usize / 60 / 8;
            rate.count(now, bytes);
            sent += bytes as f64 * 8.0;
        }
        assert!(sent < 5.2e6, "in half a second {sent}");
    }
}
