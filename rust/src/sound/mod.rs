//! The sound of the computer for a shared screen and its recording (Windows): everything that plays
//! or only one program, and never this app: the others would hear themselves.
//!
//! Windows gives the sound of a program together with everything started from it, or everything
//! except that. This is not enough when the shared program has started this app itself (opened from an
//! archive, a browser, a file manager), and when "everything except" does not work. Then the programs
//! that play are taken one by one ([`pick`]) and mixed.
//!
//! Besides, what is taken is compared with what we play ([`leak`]): programs that play all the sound
//! once more under their own name are found and left out.
//!
//! `capture` takes the sound, `track` hands it to WebRTC as a track of our own.

#[cfg(windows)]
mod capture;
mod leak;
#[cfg(windows)]
mod track;

#[cfg(windows)]
pub(crate) use capture::{Capture, Of};

/// The speaker the system plays to unless told otherwise (Windows).
pub fn default_speaker() -> Option<String> {
    #[cfg(windows)]
    return capture::default_speaker();
    #[cfg(not(windows))]
    None
}

/// Starts the sound of the shared source and returns the id of its track. `window` is its id in the
/// list of sources, `None`: a whole screen. Call from the interface thread.
pub fn open(window: Option<&str>) -> Result<String, String> {
    #[cfg(windows)]
    return track::open(window);
    #[cfg(not(windows))]
    {
        let _ = window;
        Err("not on this system".into())
    }
}

pub fn close(id: &str) {
    #[cfg(windows)]
    track::close(id);
    #[cfg(not(windows))]
    let _ = id;
}

/// How the sound is taken now, for the journal; empty: it is not.
pub fn state() -> String {
    #[cfg(windows)]
    return track::state();
    #[cfg(not(windows))]
    String::new()
}

/// Longer chains of programs do not happen; a number used again could make a ring.
#[cfg_attr(not(any(windows, test)), allow(dead_code))]
const DEPTH: usize = 64;

/// A process and those it was started from, the nearest first.
#[cfg_attr(not(any(windows, test)), allow(dead_code))]
fn line(process: u32, parent: &impl Fn(u32) -> Option<u32>) -> impl Iterator<Item = u32> {
    std::iter::successors(Some(process), |p| parent(*p)).take(DEPTH)
}

/// Which of the `playing` processes to take one by one so that `own` is not heard: each is taken with
/// everything it has started. `within`: only this program.
#[cfg_attr(not(any(windows, test)), allow(dead_code))]
fn pick(
    playing: &[u32],
    own: u32,
    within: Option<u32>,
    parent: impl Fn(u32) -> Option<u32>,
) -> Vec<u32> {
    let above: Vec<u32> = line(own, &parent).collect();
    let mut from: Vec<u32> = playing
        .iter()
        .copied()
        // 0 is the sounds of the system itself, they belong to no program.
        .filter(|p| *p != 0 && !above.contains(p))
        .filter(|p| line(*p, &parent).all(|q| q != own))
        .filter(|p| within.is_none_or(|w| line(*p, &parent).any(|q| q == w)))
        .collect();
    from.sort_unstable();
    from.dedup();
    let all = from.clone();
    // Taken already with the one that has started it.
    from.retain(|p| {
        line(*p, &parent)
            .skip(1)
            .all(|q| q == *p || !all.contains(&q))
    });
    from
}

#[cfg(test)]
mod tests {
    use super::*;

    /// 1 explorer → 10 browser → (11 its tab, 12 archiver → 20 this app → 21 its page), 30 a game.
    fn parent(p: u32) -> Option<u32> {
        match p {
            10 | 30 => Some(1),
            11 | 12 => Some(10),
            20 => Some(12),
            21 => Some(20),
            _ => None,
        }
    }

    #[test]
    fn this_app_is_never_taken() {
        assert_eq!(pick(&[0, 20, 21, 30], 20, None, parent), [30]);
        assert!(pick(&[20, 21], 20, None, parent).is_empty());
    }

    #[test]
    fn the_program_that_started_this_app_would_bring_it_along() {
        // Its tab is still heard.
        assert_eq!(pick(&[10, 11, 20, 30], 20, None, parent), [11, 30]);
        assert_eq!(pick(&[10, 11, 20, 30], 20, Some(10), parent), [11]);
    }

    #[test]
    fn nothing_is_taken_twice() {
        assert_eq!(pick(&[11, 10, 11, 30], 99, None, parent), [10, 30]);
    }

    #[test]
    fn a_ring_of_reused_numbers_ends() {
        let ring = |p: u32| (p < 9).then_some(if p == 5 { 6 } else { 5 });
        assert_eq!(pick(&[5], 99, None, ring), [5]);
    }
}
