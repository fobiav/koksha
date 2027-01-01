//! Capture of a whole screen on the video card (Windows). The usual capture takes every picture of
//! the screen in its full size through the memory of the computer: with a 4K screen it costs more
//! than the encoding. Here the extra frames are never taken, the picture is made smaller by the card,
//! and only the small one comes to the memory, in the form encoders want.
//!
//! Windows gives a screen to a program only once, and the capture of the plugin, which is also needed
//! for the sound of a stream, already holds it. So the pictures are made by a helper: the same
//! program started with [`ARGUMENT`], without a window. A driver that fails takes only the helper
//! with it. The pictures come through shared memory, the rest is lines of text.
//!
//! The pictures go into a video source of our own, and its track is found by the plugin as the track
//! of the stereo voice is ([`crate::plugin::add_track_lookup`]). If a card or a driver cannot do it,
//! [`ready`] says so before anything is shown, and the usual capture is used.
//!
//! `duplicate` takes the picture and the cursor from the system, `card` draws, [`pointer`] turns the
//! shapes of cursors into pictures, `helper` is the program that does it, `source` is the WebRTC side,
//! [`small`] the picture for the one who shares.

#[cfg(windows)]
mod card;
#[cfg(windows)]
mod duplicate;
#[cfg(windows)]
mod helper;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
mod pointer;
#[cfg(any(windows, test))]
#[cfg_attr(not(windows), allow(dead_code))]
mod small;
#[cfg(windows)]
mod source;

/// The program started with it is the helper.
#[cfg(windows)]
const ARGUMENT: &str = "--capture-screen";

/// What to capture and how.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Want {
    /// The number of the screen, as WebRTC counts them.
    pub screen: i64,
    /// The picture is not larger than this.
    pub width: u32,
    pub height: u32,
    pub fps: u32,
    pub cursor: bool,
}

#[cfg(windows)]
impl Want {
    fn arguments(self) -> [String; 5] {
        [
            self.screen.to_string(),
            self.width.to_string(),
            self.height.to_string(),
            self.fps.to_string(),
            u8::from(self.cursor).to_string(),
        ]
    }

    fn parse(mut from: impl Iterator<Item = String>) -> Option<Self> {
        let mut next = || from.next()?.parse::<i64>().ok();
        Some(Self {
            screen: next()?,
            width: next()?.try_into().ok()?,
            height: next()?.try_into().ok()?,
            fps: next()?.try_into().ok()?,
            cursor: next()? != 0,
        })
    }
}

/// A picture of the screen as it goes to the encoder: I420 with rows of `row` bytes; both colours
/// lie side by side under the brightness.
#[cfg(any(windows, test))]
struct Ready<'a> {
    width: usize,
    height: usize,
    row: usize,
    bytes: &'a [u8],
}

/// A small picture for the one who shares: RGBA.
pub struct Preview {
    pub width: u32,
    pub height: u32,
    pub rgba: Vec<u8>,
}

/// Starts the capture and returns the id of its track. Whether it works says [`ready`]. Call from the
/// interface thread.
pub fn open(want: Want) -> Result<String, String> {
    #[cfg(windows)]
    return source::open(want);
    #[cfg(not(windows))]
    {
        let _ = want;
        Err("not on this system".into())
    }
}

/// Waits for the first picture; an error says why the capture is not possible here. Not on the
/// interface thread.
pub fn ready(id: &str) -> Result<(), String> {
    #[cfg(windows)]
    return source::ready(id);
    #[cfg(not(windows))]
    {
        let _ = id;
        Err("not on this system".into())
    }
}

/// The same track shows the cursor or not.
pub fn show_cursor(id: &str, on: bool) {
    #[cfg(windows)]
    source::show_cursor(id, on);
    #[cfg(not(windows))]
    let _ = (id, on);
}

pub fn close(id: &str) {
    #[cfg(windows)]
    source::close(id);
    #[cfg(not(windows))]
    let _ = id;
}

/// The last picture of a capture, not wider than `width`.
pub fn preview(id: &str, width: u32) -> Option<Preview> {
    #[cfg(windows)]
    return source::preview(id, width);
    #[cfg(not(windows))]
    {
        let _ = (id, width);
        None
    }
}

/// What the last capture does, for the journal.
pub fn state() -> String {
    #[cfg(windows)]
    return source::state();
    #[cfg(not(windows))]
    String::new()
}

/// How a screen is turned: the system gives the picture as the panel shows it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
#[cfg_attr(not(any(windows, test)), allow(dead_code))]
pub enum Turn {
    #[default]
    No,
    Right,
    Half,
    Left,
}

#[cfg_attr(not(any(windows, test)), allow(dead_code))]
impl Turn {
    /// The size of the picture as it is seen.
    fn seen(self, (w, h): (u32, u32)) -> (u32, u32) {
        match self {
            Self::No | Self::Half => (w, h),
            Self::Right | Self::Left => (h, w),
        }
    }

    /// Where a point of the seen picture (0…1) lies in the given one: `x' = row · (x, y, 1)`.
    fn rows(self) -> [[f32; 4]; 2] {
        match self {
            Self::No => [[1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0]],
            Self::Right => [[0.0, 1.0, 0.0, 0.0], [-1.0, 0.0, 1.0, 0.0]],
            Self::Half => [[-1.0, 0.0, 1.0, 0.0], [0.0, -1.0, 1.0, 0.0]],
            Self::Left => [[0.0, -1.0, 1.0, 0.0], [1.0, 0.0, 0.0, 0.0]],
        }
    }
}

/// The largest size with the same proportions within a limit, in even numbers; never larger than the
/// screen itself.
#[cfg_attr(not(any(windows, test)), allow(dead_code))]
fn fit((w, h): (u32, u32), (max_w, max_h): (u32, u32)) -> (u32, u32) {
    let scale = (f64::from(max_w) / f64::from(w.max(1)))
        .min(f64::from(max_h) / f64::from(h.max(1)))
        .min(1.0);
    let even = |v: u32| (((f64::from(v) * scale) / 2.0).round() as u32 * 2).max(2);
    (even(w), even(h))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_picture_keeps_its_proportions_within_the_limit() {
        assert_eq!(fit((3840, 2160), (1920, 1080)), (1920, 1080));
        assert_eq!(fit((2560, 1080), (1920, 1080)), (1920, 810));
        assert_eq!(fit((1080, 1920), (1920, 1080)), (608, 1080));
        assert_eq!(fit((1366, 768), (1920, 1080)), (1366, 768));
        assert_eq!(fit((1365, 767), (1920, 1080)), (1366, 768));
    }

    #[test]
    fn a_turned_screen_is_shown_upright() {
        let at = |t: Turn, x: f32, y: f32| t.rows().map(|r| r[0] * x + r[1] * y + r[2]);
        // The left top corner of what is seen, in the picture that the system gives.
        assert_eq!(at(Turn::No, 0.0, 0.0), [0.0, 0.0]);
        assert_eq!(at(Turn::Right, 0.0, 0.0), [0.0, 1.0]);
        assert_eq!(at(Turn::Half, 0.0, 0.0), [1.0, 1.0]);
        assert_eq!(at(Turn::Left, 0.0, 0.0), [1.0, 0.0]);
        assert_eq!(Turn::Left.seen((1920, 1080)), (1080, 1920));
    }
}
