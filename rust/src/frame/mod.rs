//! The windows of the app on Windows, where the title bar is drawn by the app.
//!
//! The window stays an ordinary one for the system (it snaps to the edges and animates), but its
//! frame is gone: the content takes the whole window and the system is told which part of it is the
//! title bar and which are the edges. So the system itself moves and resizes the window, from the
//! first pixel; asking it to move the window once the interface has noticed a drag starts late.
//!
//! - Windows 10 draws a line around a window as soon as it draws its shadow, and the old window
//!   theme may take the frame over. There the app draws the shadow itself: four thin windows
//!   around the window (`shadow.rs`), which are also the edges to resize it by.
//! - Windows 11 rounds the corners and draws a good shadow; the frame stays with it.

/// Where a point is in a window, in the terms of the system.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Place {
    Title,
    Left,
    Right,
    Top,
    Bottom,
    TopLeft,
    TopRight,
    BottomLeft,
    BottomRight,
}

/// A part of the screen or of a window, in its pixels; the right and the bottom are not in it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Area {
    pub left: i32,
    pub top: i32,
    pub right: i32,
    pub bottom: i32,
}

impl Area {
    pub fn has(&self, x: i32, y: i32) -> bool {
        x >= self.left && x < self.right && y >= self.top && y < self.bottom
    }
}

/// The edge of `window` under a point which is at most `reach` pixels inside it or anywhere
/// outside. The corners are longer than the edge is wide, as those of the system.
pub fn edge(window: Area, x: i32, y: i32, reach: i32) -> Option<Place> {
    let inner = Area {
        left: window.left + reach,
        top: window.top + reach,
        right: window.right - reach,
        bottom: window.bottom - reach,
    };
    if inner.has(x, y) {
        return None;
    }
    let corner = reach * 2;
    let left = x < window.left + corner;
    let right = x >= window.right - corner;
    Some(if y < window.top + corner && (left || right) {
        if left {
            Place::TopLeft
        } else {
            Place::TopRight
        }
    } else if y >= window.bottom - corner && (left || right) {
        if left {
            Place::BottomLeft
        } else {
            Place::BottomRight
        }
    } else if y < inner.top {
        Place::Top
    } else if y >= inner.bottom {
        Place::Bottom
    } else if left {
        Place::Left
    } else {
        Place::Right
    })
}

/// Prepares a window for a title bar drawn by the app. `window`: its HWND. `whole`: the window has
/// no title bar at all (a stream). Nothing on other systems.
pub fn own(window: i64, whole: bool) {
    imp::own(window, whole);
}

/// Makes a window without a frame clear where nothing is drawn in it.
pub fn clear(window: i64) {
    imp::clear(window);
}

/// Takes a window off the screen at once, without the system taking it as hidden.
pub fn cloak(window: i64) {
    imp::cloak(window);
}

/// Puts a cloaked window back, filled with `background` (`0xRRGGBB`) until its picture is there.
pub fn reveal(window: i64, background: u32) {
    imp::reveal(window, background);
}

/// A part of the title bar by which the window is dragged, in pixels of the content; `None` when it
/// is gone. `key` tells the parts of one window apart.
pub fn title(window: i64, key: i64, area: Option<Area>) {
    imp::title(window, key, area);
}

#[cfg(windows)]
mod shadow;
#[cfg(windows)]
mod windows;
#[cfg(windows)]
use self::windows as imp;

#[cfg(not(windows))]
mod imp {
    pub fn own(_window: i64, _whole: bool) {}

    pub fn clear(_window: i64) {}

    pub fn cloak(_window: i64) {}

    pub fn reveal(_window: i64, _background: u32) {}

    pub fn title(_window: i64, _key: i64, _area: Option<super::Area>) {}
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn edges_are_found_inside_and_outside() {
        let w = Area {
            left: 100,
            top: 100,
            right: 500,
            bottom: 400,
        };
        assert_eq!(edge(w, 300, 200, 4), None);
        assert_eq!(edge(w, 104, 200, 4), None);
        assert_eq!(edge(w, 103, 200, 4), Some(Place::Left));
        assert_eq!(edge(w, 95, 200, 4), Some(Place::Left));
        assert_eq!(edge(w, 496, 200, 4), Some(Place::Right));
        assert_eq!(edge(w, 300, 95, 4), Some(Place::Top));
        assert_eq!(edge(w, 300, 399, 4), Some(Place::Bottom));
        assert_eq!(edge(w, 95, 95, 4), Some(Place::TopLeft));
        assert_eq!(edge(w, 106, 101, 4), Some(Place::TopLeft));
        assert_eq!(edge(w, 505, 390, 4), Some(Place::Right));
        assert_eq!(edge(w, 505, 395, 4), Some(Place::BottomRight));
        assert_eq!(edge(w, 95, 405, 4), Some(Place::BottomLeft));
    }
}
