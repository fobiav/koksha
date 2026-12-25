//! The picture of a screen and its cursor from the system (Desktop Duplication).

use windows::Win32::Foundation::{E_ACCESSDENIED, HMODULE};
use windows::Win32::Graphics::Direct3D::D3D_DRIVER_TYPE_UNKNOWN;
use windows::Win32::Graphics::Direct3D11::*;
use windows::Win32::Graphics::Dxgi::Common::*;
use windows::Win32::Graphics::Dxgi::*;
use windows::Win32::Graphics::Gdi::{DISPLAY_DEVICEW, EnumDisplayDevicesW};
use windows::core::{Interface, PCWSTR, Result};

use super::Turn;
use super::card::Painter;
use super::pointer::{Kind, shape};

/// A screen by its number.
fn output(number: i64) -> Result<(IDXGIAdapter, IDXGIOutput)> {
    let mut device = DISPLAY_DEVICEW {
        cb: size_of::<DISPLAY_DEVICEW>() as u32,
        ..Default::default()
    };
    // SAFETY: a structure with its size filled in; the lists of the system end with an error.
    unsafe {
        let number = u32::try_from(number).map_err(|_| DXGI_ERROR_NOT_FOUND)?;
        if !EnumDisplayDevicesW(PCWSTR::null(), number, &mut device, 0).as_bool() {
            return Err(DXGI_ERROR_NOT_FOUND.into());
        }
        let factory: IDXGIFactory1 = CreateDXGIFactory1()?;
        for a in 0.. {
            let adapter = factory.EnumAdapters(a)?;
            for o in 0.. {
                let Ok(output) = adapter.EnumOutputs(o) else {
                    break;
                };
                if output.GetDesc()?.DeviceName == device.DeviceName {
                    return Ok((adapter, output));
                }
            }
        }
    }
    Err(DXGI_ERROR_NOT_FOUND.into())
}

/// What has changed since the last look.
pub enum Look {
    Changed,
    Same,
}

pub struct Duplicate {
    output: IDXGIOutput,
    /// `None`: the system has taken it away for a while (another mode of the screen, a question of
    /// an administrator).
    frames: Option<IDXGIOutputDuplication>,
    pub painter: Painter,
    pub turn: Turn,
    size: (u32, u32),
    /// The corner of the cursor, if it is on this screen.
    pub pointer: Option<(i32, i32)>,
    held: bool,
    /// The first picture is whole, though nothing has changed on the screen.
    fresh: bool,
    shape: Vec<u8>,
}

impl Duplicate {
    pub fn open(screen: i64) -> Result<Self> {
        let (adapter, output) = output(screen)?;
        let (mut device, mut context) = (None, None);
        // SAFETY: both references are given by the system and checked.
        unsafe {
            D3D11CreateDevice(
                &adapter,
                D3D_DRIVER_TYPE_UNKNOWN,
                HMODULE::default(),
                D3D11_CREATE_DEVICE_BGRA_SUPPORT,
                None,
                D3D11_SDK_VERSION,
                Some(&mut device),
                None,
                Some(&mut context),
            )?;
        }
        let device: ID3D11Device = device.ok_or(DXGI_ERROR_NOT_FOUND)?;
        // A game takes all of the card; this work is short and must not wait for its frames.
        // SAFETY: a setting of a live object.
        let _ = unsafe { device.cast::<IDXGIDevice>()?.SetGPUThreadPriority(7) };
        let mut opened = Self {
            output,
            frames: None,
            painter: Painter::new(device, context.ok_or(DXGI_ERROR_NOT_FOUND)?)?,
            turn: Turn::No,
            size: (0, 0),
            pointer: None,
            held: false,
            fresh: true,
            shape: Vec::new(),
        };
        opened.connect()?;
        Ok(opened)
    }

    /// The size of the screen as it is seen.
    pub fn seen(&self) -> (u32, u32) {
        self.size
    }

    fn connect(&mut self) -> Result<()> {
        let device = &self.painter.device;
        // SAFETY: usual calls with live objects.
        let frames = unsafe {
            // A screen with a wide range of colours is given in usual ones.
            let usual = self
                .output
                .cast::<IDXGIOutput5>()
                .and_then(|o| o.DuplicateOutput1(device, 0, &[DXGI_FORMAT_B8G8R8A8_UNORM]));
            match usual {
                Ok(frames) => frames,
                Err(e) if e.code() == E_ACCESSDENIED => return Err(e),
                Err(_) => self
                    .output
                    .cast::<IDXGIOutput1>()?
                    .DuplicateOutput(device)?,
            }
        };
        // SAFETY: a question to a live object.
        let about = unsafe { frames.GetDesc() };
        self.turn = match about.Rotation {
            DXGI_MODE_ROTATION_ROTATE90 => Turn::Right,
            DXGI_MODE_ROTATION_ROTATE180 => Turn::Half,
            DXGI_MODE_ROTATION_ROTATE270 => Turn::Left,
            _ => Turn::No,
        };
        self.size = (about.ModeDesc.Width, about.ModeDesc.Height);
        self.frames = Some(frames);
        self.held = false;
        self.fresh = true;
        Ok(())
    }

    /// Takes everything that has happened since the last call as one picture; waits for a change not
    /// longer than `wait` milliseconds. An error: there is no picture now, try again a little later.
    pub fn look(&mut self, wait: u32) -> Result<Look> {
        if self.frames.is_none() {
            self.connect()?;
        }
        let look = self.take(wait);
        if look.is_err() {
            self.frames = None;
        }
        look
    }

    fn take(&mut self, wait: u32) -> Result<Look> {
        let Some(frames) = self.frames.clone() else {
            return Err(DXGI_ERROR_ACCESS_LOST.into());
        };
        // SAFETY: the picture is given back before the next one is asked for; the shape of the
        // cursor is written to memory of the size the system asked for.
        unsafe {
            if std::mem::take(&mut self.held) {
                frames.ReleaseFrame()?;
            }
            let mut about = DXGI_OUTDUPL_FRAME_INFO::default();
            let mut picture = None;
            match frames.AcquireNextFrame(wait, &mut about, &mut picture) {
                Ok(()) => self.held = true,
                Err(e) if e.code() == DXGI_ERROR_WAIT_TIMEOUT => return Ok(Look::Same),
                Err(e) => return Err(e),
            }
            let mut look = Look::Same;
            if (about.LastPresentTime != 0 || self.fresh)
                && let Some(picture) = picture
            {
                self.fresh = false;
                self.painter.keep(&picture.cast()?)?;
                look = Look::Changed;
            }
            if about.LastMouseUpdateTime != 0 {
                let p = about.PointerPosition;
                self.pointer = p.Visible.as_bool().then_some((p.Position.x, p.Position.y));
                look = Look::Changed;
            }
            if about.PointerShapeBufferSize > 0 {
                self.shape.resize(about.PointerShapeBufferSize as usize, 0);
                let mut kind = DXGI_OUTDUPL_POINTER_SHAPE_INFO::default();
                let mut needed = 0;
                frames.GetFramePointerShape(
                    self.shape.len() as u32,
                    self.shape.as_mut_ptr().cast(),
                    &mut needed,
                    &mut kind,
                )?;
                let known = match DXGI_OUTDUPL_POINTER_SHAPE_TYPE(kind.Type as i32) {
                    DXGI_OUTDUPL_POINTER_SHAPE_TYPE_MONOCHROME => Kind::Masks,
                    DXGI_OUTDUPL_POINTER_SHAPE_TYPE_MASKED_COLOR => Kind::Masked,
                    _ => Kind::Colour,
                };
                let row = kind.Pitch as usize;
                if let Some(s) = shape(known, kind.Width, kind.Height, row, &self.shape) {
                    self.painter
                        .set_pointer(s.size, &s.usual, s.inverting.as_deref())?;
                }
                look = Look::Changed;
            }
            Ok(look)
        }
    }
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use super::*;
    use crate::overlay::{Layer, Patch, excluded, hide, show};

    /// Needs a real desktop: `cargo test screen:: -- --ignored`.
    #[test]
    #[ignore = "draws on the screen"]
    fn a_stream_has_neither_drawings_nor_the_cursor() {
        use windows::Win32::UI::WindowsAndMessaging::SetCursorPos;
        let mut screen = Duplicate::open(0).expect("the screen");
        let size = screen.seen();
        // How bright the squares under a drawing and under the cursor are: the least and the most.
        let mut look = |what: &str| {
            for _ in 0..10 {
                let _ = screen.look(50);
            }
            let turn = screen.turn;
            let seen = screen
                .painter
                .paint(size, turn, None, |p| {
                    [(205, 205), (300, 300)].map(|(x, y): (usize, usize)| {
                        let rows = (y..y + 14).map(|y| &p.bytes[y * p.row + x..][..14]);
                        let all = || rows.clone().flatten().copied();
                        (all().min(), all().max())
                    })
                })
                .expect("a picture");
            println!("== {what}: {seen:?}");
            seen
        };
        let place = |x, y| {
            // SAFETY: moves the cursor.
            let _ = unsafe { SetCursorPos(x, y) };
            std::thread::sleep(Duration::from_millis(200));
        };
        let drawing = |rgba: [u8; 4], empty| Layer {
            size,
            empty,
            patch: Patch {
                x: 200,
                y: 200,
                width: 40,
                height: 40,
                rgba: rgba.repeat(40 * 40),
            },
        };
        place(50, 50);
        look("nothing");
        assert!(show("0", false, drawing([255; 4], false)));
        std::thread::sleep(Duration::from_millis(500));
        println!("== kept out: {}", excluded());
        let white = look("a white drawing");
        assert!(show("0", false, drawing([0, 0, 0, 255], false)));
        std::thread::sleep(Duration::from_millis(200));
        let black = look("a black drawing");
        place(302, 302);
        let pointed = look("a black drawing and the cursor");
        hide();
        assert_eq!(white, black, "the drawing is in the stream");
        assert_eq!(black, pointed, "the cursor is in the stream");
    }
}
