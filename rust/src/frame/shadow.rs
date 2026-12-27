//! The shadow of a window, drawn by the app: four thin see-through windows along its sides. They
//! belong to the window, so the system keeps them next to it, and never take the focus.

use std::cell::{Cell, RefCell};

use windows::Win32::Foundation::{COLORREF, HWND, LPARAM, LRESULT, POINT, SIZE, WPARAM};
use windows::Win32::Graphics::Gdi::{
    AC_SRC_ALPHA, AC_SRC_OVER, BI_RGB, BITMAPINFO, BITMAPINFOHEADER, BLENDFUNCTION,
    CreateCompatibleDC, CreateDIBSection, DIB_RGB_COLORS, DeleteDC, DeleteObject, SelectObject,
};
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, GW_OWNER, GetWindow, HTNOWHERE, MA_NOACTIVATE,
    RegisterClassW, SW_HIDE, SW_SHOWNOACTIVATE, SWP_NOACTIVATE, SWP_NOOWNERZORDER, SWP_NOSIZE,
    SWP_NOZORDER, SendMessageW, SetForegroundWindow, SetWindowPos, ShowWindow, ULW_ALPHA,
    UpdateLayeredWindow, WM_CLOSE, WM_MOUSEACTIVATE, WM_NCHITTEST, WM_NCLBUTTONDBLCLK,
    WM_NCLBUTTONDOWN, WM_NCLBUTTONUP, WM_SHOWWINDOW, WNDCLASSW, WS_EX_LAYERED, WS_EX_NOACTIVATE,
    WS_EX_TOOLWINDOW, WS_POPUP,
};
use windows::core::{PCWSTR, w};

use super::Area;

pub const CLASS: PCWSTR = w!("KokshaShadow");

/// Of an ordinary screen: how far the shadow goes.
const REACH: f64 = 12.0;

/// How dark it is, 0 to 255: half of it right at the edge.
const DARK: f64 = 96.0;

/// Asked of the window by its shadow: what is at a point of the screen outside of it.
pub const EDGE_OUTSIDE: u32 = windows::Win32::UI::WindowsAndMessaging::WM_APP + 0x3a7;

pub struct Shadow {
    /// The top, the right, the bottom and the left one; the vertical ones have the corners.
    sides: [HWND; 4],
    drawn: RefCell<Option<(Area, i32)>>,
    shown: Cell<bool>,
}

impl Shadow {
    pub fn new(owner: HWND) -> Option<Shadow> {
        // SAFETY: a class of our own with a procedure that lives as long as the program; registering
        // it again is refused.
        let instance = unsafe {
            let instance = GetModuleHandleW(None).ok()?;
            RegisterClassW(&WNDCLASSW {
                lpfnWndProc: Some(side),
                hInstance: instance.into(),
                lpszClassName: CLASS,
                ..Default::default()
            });
            instance
        };
        let mut sides = [HWND::default(); 4];
        for place in &mut sides {
            // SAFETY: a new window of our class, owned by a window of this thread.
            let made = unsafe {
                CreateWindowExW(
                    WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
                    CLASS,
                    PCWSTR::null(),
                    WS_POPUP,
                    0,
                    0,
                    0,
                    0,
                    Some(owner),
                    None,
                    Some(instance.into()),
                    None,
                )
            };
            match made {
                Ok(hwnd) => *place = hwnd,
                Err(_) => {
                    destroy(&sides);
                    return None;
                }
            }
        }
        Some(Shadow {
            sides,
            drawn: RefCell::new(None),
            shown: Cell::new(false),
        })
    }

    pub fn hide(&self) {
        if self.shown.replace(false) {
            for hwnd in self.sides {
                // SAFETY: our window.
                let _ = unsafe { ShowWindow(hwnd, SW_HIDE) };
            }
        }
    }

    /// Around `window`, a place on a screen with `scale`.
    pub fn show(&self, window: Area, scale: f64) {
        let reach = (REACH * scale).round() as i32;
        let before = self.drawn.replace(Some((window, reach)));
        if before != Some((window, reach)) {
            let same_size = before.is_some_and(|(b, r)| {
                r == reach
                    && b.right - b.left == window.right - window.left
                    && b.bottom - b.top == window.bottom - window.top
            });
            for (hwnd, area) in self.sides.into_iter().zip(places(window, reach)) {
                if same_size {
                    // SAFETY: our window.
                    let _ = unsafe {
                        SetWindowPos(
                            hwnd,
                            None,
                            area.left,
                            area.top,
                            0,
                            0,
                            SWP_NOSIZE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE,
                        )
                    };
                } else {
                    draw(hwnd, area, window, reach);
                }
            }
        }
        if !self.shown.replace(true) {
            for hwnd in self.sides {
                // SAFETY: our window.
                let _ = unsafe { ShowWindow(hwnd, SW_SHOWNOACTIVATE) };
            }
        }
    }
}

impl Drop for Shadow {
    fn drop(&mut self) {
        destroy(&self.sides);
    }
}

fn destroy(sides: &[HWND]) {
    for hwnd in sides {
        if !hwnd.is_invalid() {
            // SAFETY: made by us; the system may have closed it already with its owner.
            let _ = unsafe { DestroyWindow(*hwnd) };
        }
    }
}

fn places(w: Area, reach: i32) -> [Area; 4] {
    let (top, bottom) = (w.top - reach, w.bottom + reach);
    let side = |left: i32| Area {
        left,
        top,
        right: left + reach,
        bottom,
    };
    [
        Area {
            top,
            bottom: w.top,
            ..w
        },
        side(w.right),
        Area {
            top: w.bottom,
            bottom,
            ..w
        },
        side(w.left - reach),
    ]
}

/// The share of the shadow at a distance from an edge, in parts of its reach: a half at the edge
/// itself, next to nothing at the reach, all of it deep inside.
fn share(distance: f64) -> f64 {
    1.0 / (1.0 + (4.5 * distance).exp())
}

/// The darkness in every row or column of `from..to` when the window takes `low..high` of them.
fn profile(from: i32, to: i32, low: i32, high: i32, reach: i32) -> Vec<f64> {
    let reach = f64::from(reach.max(1));
    (from..to)
        .map(|at| {
            let at = f64::from(at) + 0.5;
            share((f64::from(low) - at) / reach) * share((at - f64::from(high)) / reach)
        })
        .collect()
}

fn draw(hwnd: HWND, area: Area, window: Area, reach: i32) {
    let (width, height) = (area.right - area.left, area.bottom - area.top);
    if width <= 0 || height <= 0 {
        return;
    }
    let across = profile(area.left, area.right, window.left, window.right, reach);
    let down = profile(area.top, area.bottom, window.top, window.bottom, reach);
    let info = BITMAPINFO {
        bmiHeader: BITMAPINFOHEADER {
            biSize: size_of::<BITMAPINFOHEADER>() as u32,
            biWidth: width,
            biHeight: -height,
            biPlanes: 1,
            biBitCount: 32,
            biCompression: BI_RGB.0,
            ..Default::default()
        },
        ..Default::default()
    };
    let mut bits = std::ptr::null_mut();
    // SAFETY: the picture has `width * height` points of four bytes and lives until `DeleteObject`;
    // everything made here is freed here.
    unsafe {
        let dc = CreateCompatibleDC(None);
        if let Ok(picture) = CreateDIBSection(None, &info, DIB_RGB_COLORS, &mut bits, None, 0) {
            let points =
                std::slice::from_raw_parts_mut(bits.cast::<u32>(), (width * height) as usize);
            for (row, down) in points.chunks_exact_mut(width as usize).zip(&down) {
                for (point, across) in row.iter_mut().zip(&across) {
                    // Black, so only how solid it is matters. The mouse goes through a point with 0.
                    *point = ((DARK * across * down).round() as u32).clamp(1, 255) << 24;
                }
            }
            let before = SelectObject(dc, picture.into());
            let place = POINT {
                x: area.left,
                y: area.top,
            };
            let size = SIZE {
                cx: width,
                cy: height,
            };
            let blend = BLENDFUNCTION {
                BlendOp: AC_SRC_OVER as u8,
                SourceConstantAlpha: 255,
                AlphaFormat: AC_SRC_ALPHA as u8,
                ..Default::default()
            };
            let _ = UpdateLayeredWindow(
                hwnd,
                None,
                Some(&place),
                Some(&size),
                Some(dc),
                Some(&POINT::default()),
                COLORREF(0),
                Some(&blend),
                ULW_ALPHA,
            );
            SelectObject(dc, before);
            let _ = DeleteObject(picture.into());
        }
        let _ = DeleteDC(dc);
    }
}

/// The window is resized by its shadow: the mouse there is the mouse at the edge of the window.
unsafe extern "system" fn side(
    hwnd: HWND,
    message: u32,
    wparam: WPARAM,
    lparam: LPARAM,
) -> LRESULT {
    // SAFETY: messages of our own window are passed on to its owner, a window of the same thread.
    unsafe {
        let owner = GetWindow(hwnd, GW_OWNER).unwrap_or_default();
        match message {
            WM_NCHITTEST if owner.is_invalid() => LRESULT(HTNOWHERE as isize),
            WM_NCHITTEST => SendMessageW(owner, EDGE_OUTSIDE, None, Some(lparam)),
            WM_MOUSEACTIVATE => {
                let _ = SetForegroundWindow(owner);
                LRESULT(MA_NOACTIVATE as isize)
            }
            WM_NCLBUTTONDOWN | WM_NCLBUTTONUP | WM_NCLBUTTONDBLCLK => {
                SendMessageW(owner, message, Some(wparam), Some(lparam))
            }
            // A reason means that this is the system: it brings back what it has hidden together with
            // the window, even around a window that has become maximised meanwhile. The window itself
            // shows and hides its shadow.
            WM_SHOWWINDOW if lparam.0 != 0 => LRESULT(0),
            WM_CLOSE => LRESULT(0),
            _ => DefWindowProcW(hwnd, message, wparam, lparam),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_shadow_fades_and_leaves_no_gaps() {
        let w = Area {
            left: 100,
            top: 50,
            right: 400,
            bottom: 300,
        };
        let [top, right, bottom, left] = places(w, 12);
        assert_eq!(
            (top.left, top.right, top.top, top.bottom),
            (100, 400, 38, 50)
        );
        assert_eq!((bottom.top, bottom.bottom), (300, 312));
        assert_eq!(
            (left.left, left.right, left.top, left.bottom),
            (88, 100, 38, 312)
        );
        assert_eq!((right.left, right.right), (400, 412));
        let fade = profile(88, 100, 100, 400, 12);
        assert!(fade.windows(2).all(|p| p[0] < p[1]), "{fade:?}");
        assert!(fade[0] < 0.02 && fade[11] > 0.4);
        // The same darkness on both sides of the seam at a corner.
        let whole = profile(88, 412, 100, 400, 12);
        assert!((whole[11] - whole[12]).abs() < 0.12);
    }
}
