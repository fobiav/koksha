//! Work of the video card with a captured screen: a smaller picture, the cursor on it, brightness
//! and colours apart. Everything lies in the memory of the card until the last, small, picture.

use windows::Win32::Graphics::Direct3D::Fxc::D3DCompile;
use windows::Win32::Graphics::Direct3D::*;
use windows::Win32::Graphics::Direct3D11::*;
use windows::Win32::Graphics::Dxgi::Common::*;
use windows::core::{PCSTR, Result, s};

use super::Turn;

const SHADER: &str = include_str!("shader.hlsl");

fn compile(entry: PCSTR, target: PCSTR) -> Result<ID3DBlob> {
    let mut code = None;
    // SAFETY: the text lives during the call.
    unsafe {
        D3DCompile(
            SHADER.as_ptr().cast(),
            SHADER.len(),
            None,
            None,
            None,
            entry,
            target,
            0,
            0,
            &mut code,
            None,
        )?;
    }
    code.ok_or(windows::Win32::Foundation::E_FAIL.into())
}

fn bytes(code: &ID3DBlob) -> &[u8] {
    // SAFETY: the memory belongs to the object.
    unsafe {
        std::slice::from_raw_parts(code.GetBufferPointer().cast::<u8>(), code.GetBufferSize())
    }
}

/// What the shaders are told, see `shader.hlsl`.
#[repr(C)]
#[derive(Clone, Copy, Default)]
struct Where {
    x_row: [f32; 4],
    y_row: [f32; 4],
    half_step: [f32; 4],
}

/// A picture that is drawn and then read by the next step.
struct Canvas {
    texture: ID3D11Texture2D,
    into: ID3D11RenderTargetView,
    from: ID3D11ShaderResourceView,
}

/// The cursor for drawing: the usual points, and those that invert what is under them.
struct Pointer {
    usual: ID3D11ShaderResourceView,
    inverting: Option<ID3D11ShaderResourceView>,
    size: (u32, u32),
}

/// A picture of the screen as it goes to the encoder: I420 with rows of `row` bytes; both colours
/// lie side by side under the brightness.
pub struct Ready<'a> {
    pub width: usize,
    pub height: usize,
    pub row: usize,
    pub bytes: &'a [u8],
}

pub struct Painter {
    pub device: ID3D11Device,
    context: ID3D11DeviceContext,
    whole: ID3D11VertexShader,
    part: ID3D11VertexShader,
    smaller: ID3D11PixelShader,
    as_is: ID3D11PixelShader,
    planes: [ID3D11PixelShader; 3],
    about: ID3D11Buffer,
    sampler: ID3D11SamplerState,
    over: ID3D11BlendState,
    invert: ID3D11BlendState,
    /// The screen without the cursor, as it was seen last.
    screen: Option<(
        ID3D11Texture2D,
        ID3D11ShaderResourceView,
        D3D11_TEXTURE2D_DESC,
    )>,
    small: Option<(Canvas, Canvas, ID3D11Texture2D, (u32, u32))>,
    pointer: Option<Pointer>,
}

fn blend(device: &ID3D11Device, from: D3D11_BLEND) -> Result<ID3D11BlendState> {
    let mut about = D3D11_BLEND_DESC::default();
    about.RenderTarget[0] = D3D11_RENDER_TARGET_BLEND_DESC {
        BlendEnable: true.into(),
        SrcBlend: from,
        DestBlend: D3D11_BLEND_INV_SRC_ALPHA,
        BlendOp: D3D11_BLEND_OP_ADD,
        SrcBlendAlpha: D3D11_BLEND_ZERO,
        DestBlendAlpha: D3D11_BLEND_ONE,
        BlendOpAlpha: D3D11_BLEND_OP_ADD,
        RenderTargetWriteMask: D3D11_COLOR_WRITE_ENABLE_ALL.0 as u8,
    };
    let mut state = None;
    // SAFETY: the description lives during the call.
    unsafe { device.CreateBlendState(&about, Some(&mut state))? };
    state.ok_or(windows::Win32::Foundation::E_FAIL.into())
}

impl Painter {
    pub fn new(device: ID3D11Device, context: ID3D11DeviceContext) -> Result<Self> {
        let fail = || windows::core::Error::from(windows::Win32::Foundation::E_FAIL);
        // SAFETY: usual calls of Direct3D with descriptions that live during them.
        unsafe {
            let vertex = |entry| -> Result<ID3D11VertexShader> {
                let mut made = None;
                let code = compile(entry, s!("vs_4_0"))?;
                device.CreateVertexShader(bytes(&code), None, Some(&mut made))?;
                made.ok_or_else(fail)
            };
            let pixel = |entry| -> Result<ID3D11PixelShader> {
                let mut made = None;
                let code = compile(entry, s!("ps_4_0"))?;
                device.CreatePixelShader(bytes(&code), None, Some(&mut made))?;
                made.ok_or_else(fail)
            };
            let mut about = None;
            device.CreateBuffer(
                &D3D11_BUFFER_DESC {
                    ByteWidth: size_of::<Where>() as u32,
                    Usage: D3D11_USAGE_DEFAULT,
                    BindFlags: D3D11_BIND_CONSTANT_BUFFER.0 as u32,
                    ..Default::default()
                },
                None,
                Some(&mut about),
            )?;
            let mut sampler = None;
            device.CreateSamplerState(
                &D3D11_SAMPLER_DESC {
                    Filter: D3D11_FILTER_MIN_MAG_LINEAR_MIP_POINT,
                    AddressU: D3D11_TEXTURE_ADDRESS_CLAMP,
                    AddressV: D3D11_TEXTURE_ADDRESS_CLAMP,
                    AddressW: D3D11_TEXTURE_ADDRESS_CLAMP,
                    MaxLOD: f32::MAX,
                    ..Default::default()
                },
                Some(&mut sampler),
            )?;
            Ok(Self {
                whole: vertex(s!("over_all"))?,
                part: vertex(s!("over_part"))?,
                smaller: pixel(s!("smaller"))?,
                as_is: pixel(s!("as_is"))?,
                planes: [pixel(s!("light"))?, pixel(s!("blue"))?, pixel(s!("red"))?],
                about: about.ok_or_else(fail)?,
                sampler: sampler.ok_or_else(fail)?,
                over: blend(&device, D3D11_BLEND_ONE)?,
                invert: blend(&device, D3D11_BLEND_INV_DEST_COLOR)?,
                screen: None,
                small: None,
                pointer: None,
                device,
                context,
            })
        }
    }

    fn texture(
        &self,
        about: &D3D11_TEXTURE2D_DESC,
        data: Option<&[u8]>,
    ) -> Result<ID3D11Texture2D> {
        let data = data.map(|bytes| D3D11_SUBRESOURCE_DATA {
            pSysMem: bytes.as_ptr().cast(),
            SysMemPitch: about.Width * 4,
            SysMemSlicePitch: 0,
        });
        let mut made = None;
        // SAFETY: the data is as large as the description says (checked by the caller).
        unsafe {
            self.device.CreateTexture2D(
                about,
                data.as_ref().map(std::ptr::from_ref),
                Some(&mut made),
            )?;
        }
        made.ok_or(windows::Win32::Foundation::E_FAIL.into())
    }

    fn view(&self, texture: &ID3D11Texture2D) -> Result<ID3D11ShaderResourceView> {
        let mut made = None;
        // SAFETY: a live texture.
        unsafe {
            self.device
                .CreateShaderResourceView(texture, None, Some(&mut made))?;
        }
        made.ok_or(windows::Win32::Foundation::E_FAIL.into())
    }

    fn canvas(&self, size: (u32, u32), format: DXGI_FORMAT) -> Result<Canvas> {
        let texture = self.texture(&plain(size, format), None)?;
        let mut into = None;
        // SAFETY: a live texture.
        unsafe {
            self.device
                .CreateRenderTargetView(&texture, None, Some(&mut into))?;
        }
        Ok(Canvas {
            into: into.ok_or(windows::Win32::Foundation::E_FAIL)?,
            from: self.view(&texture)?,
            texture,
        })
    }

    /// Keeps a new picture of the screen.
    pub fn keep(&mut self, captured: &ID3D11Texture2D) -> Result<()> {
        let mut about = D3D11_TEXTURE2D_DESC::default();
        // SAFETY: live textures of one device and, after the check, of one size and format.
        unsafe {
            captured.GetDesc(&mut about);
            let same = self.screen.as_ref().is_some_and(|(_, _, d)| {
                (d.Width, d.Height, d.Format) == (about.Width, about.Height, about.Format)
            });
            if !same {
                let mut own = plain((about.Width, about.Height), about.Format);
                own.BindFlags = D3D11_BIND_SHADER_RESOURCE.0 as u32;
                let texture = self.texture(&own, None)?;
                let view = self.view(&texture)?;
                self.screen = Some((texture, view, own));
            }
            if let Some((texture, _, _)) = &self.screen {
                self.context
                    .CopySubresourceRegion(texture, 0, 0, 0, 0, captured, 0, None);
            }
        }
        Ok(())
    }

    /// A new shape of the cursor: points in BGRA with the colour multiplied by the opacity.
    pub fn set_pointer(
        &mut self,
        size: (u32, u32),
        usual: &[u8],
        inverting: Option<&[u8]>,
    ) -> Result<()> {
        let len = size.0 as usize * size.1 as usize * 4;
        if len == 0 || usual.len() != len || inverting.is_some_and(|i| i.len() != len) {
            self.pointer = None;
            return Ok(());
        }
        let mut about = plain(size, DXGI_FORMAT_B8G8R8A8_UNORM);
        about.BindFlags = D3D11_BIND_SHADER_RESOURCE.0 as u32;
        let load = |bytes| self.view(&self.texture(&about, Some(bytes))?);
        self.pointer = Some(Pointer {
            usual: load(usual)?,
            inverting: inverting.map(load).transpose()?,
            size,
        });
        Ok(())
    }

    fn tell(&self, about: Where) {
        // SAFETY: the buffer is as long as the structure.
        unsafe {
            self.context
                .UpdateSubresource(&self.about, 0, None, (&raw const about).cast(), 0, 0);
        }
    }

    fn draw(
        &self,
        into: &ID3D11RenderTargetView,
        area: [u32; 4],
        shader: &ID3D11PixelShader,
        from: &ID3D11ShaderResourceView,
    ) {
        let [x, y, w, h] = area.map(|v| v as f32);
        // SAFETY: all the objects are live and of one device.
        unsafe {
            let c = &self.context;
            c.OMSetRenderTargets(Some(&[Some(into.clone())]), None);
            c.RSSetViewports(Some(&[D3D11_VIEWPORT {
                TopLeftX: x,
                TopLeftY: y,
                Width: w,
                Height: h,
                MinDepth: 0.0,
                MaxDepth: 1.0,
            }]));
            c.PSSetShader(shader, None);
            c.PSSetShaderResources(0, Some(&[Some(from.clone())]));
        }
    }

    /// The kept screen in the size `size` (even numbers), with the cursor at `pointer` (its corner in
    /// points of the screen as it is seen), goes to `give`.
    pub fn paint<T>(
        &mut self,
        size: (u32, u32),
        turn: Turn,
        pointer: Option<(i32, i32)>,
        give: impl FnOnce(Ready) -> T,
    ) -> Result<Option<T>> {
        if self.small.as_ref().is_none_or(|(_, _, _, s)| *s != size) {
            let both = (size.0, size.1 * 3 / 2);
            let mut staging = plain(both, DXGI_FORMAT_R8_UNORM);
            staging.BindFlags = 0;
            staging.Usage = D3D11_USAGE_STAGING;
            staging.CPUAccessFlags = D3D11_CPU_ACCESS_READ.0 as u32;
            self.small = Some((
                self.canvas(size, DXGI_FORMAT_B8G8R8A8_UNORM)?,
                self.canvas(both, DXGI_FORMAT_R8_UNORM)?,
                self.texture(&staging, None)?,
                size,
            ));
        }
        let (Some((_, screen, about)), Some((picture, planes, staging, _))) =
            (&self.screen, &self.small)
        else {
            return Ok(None);
        };
        let (w, h) = size;
        let seen = turn.seen((about.Width, about.Height));
        let c = &self.context;
        // SAFETY: all the objects are live and of one device; the memory is read while it is mapped.
        unsafe {
            c.IASetPrimitiveTopology(D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
            c.VSSetShader(&self.whole, None);
            c.VSSetConstantBuffers(0, Some(&[Some(self.about.clone())]));
            c.PSSetConstantBuffers(0, Some(&[Some(self.about.clone())]));
            c.PSSetSamplers(0, Some(&[Some(self.sampler.clone())]));
            c.OMSetBlendState(None, None, u32::MAX);
            let [x_row, y_row] = turn.rows();
            let (dx, dy) = (0.5 / w as f32, 0.5 / h as f32);
            self.tell(Where {
                x_row,
                y_row,
                half_step: [
                    x_row[0].abs() * dx + x_row[1].abs() * dy,
                    y_row[0].abs() * dx + y_row[1].abs() * dy,
                    0.0,
                    0.0,
                ],
            });
            self.draw(&picture.into, [0, 0, w, h], &self.smaller, screen);
            c.Draw(3, 0);

            if let (Some(p), Some((x, y))) = (&self.pointer, pointer) {
                let to_x = |v: f32| v / seen.0 as f32 * 2.0;
                let to_y = |v: f32| v / seen.1 as f32 * -2.0;
                self.tell(Where {
                    x_row: [to_x(x as f32) - 1.0, to_y(y as f32) + 1.0, 0.0, 0.0],
                    y_row: [to_x(p.size.0 as f32), to_y(p.size.1 as f32), 0.0, 0.0],
                    ..Default::default()
                });
                c.VSSetShader(&self.part, None);
                c.IASetPrimitiveTopology(D3D_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP);
                self.draw(&picture.into, [0, 0, w, h], &self.as_is, &p.usual);
                c.OMSetBlendState(&self.over, None, u32::MAX);
                c.Draw(4, 0);
                if let Some(inverting) = &p.inverting {
                    self.draw(&picture.into, [0, 0, w, h], &self.as_is, inverting);
                    c.OMSetBlendState(&self.invert, None, u32::MAX);
                    c.Draw(4, 0);
                }
                c.OMSetBlendState(None, None, u32::MAX);
                c.VSSetShader(&self.whole, None);
                c.IASetPrimitiveTopology(D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
            }

            let areas = [[0, 0, w, h], [0, h, w / 2, h / 2], [w / 2, h, w / 2, h / 2]];
            for (area, shader) in areas.into_iter().zip(&self.planes) {
                self.draw(&planes.into, area, shader, &picture.from);
                c.Draw(3, 0);
            }
            // The next picture is drawn where this one was read from.
            c.PSSetShaderResources(0, Some(&[None]));
            c.OMSetRenderTargets(None, None);
            c.CopyResource(staging, &planes.texture);
            let mut map = D3D11_MAPPED_SUBRESOURCE::default();
            c.Map(staging, 0, D3D11_MAP_READ, 0, Some(&mut map))?;
            let row = map.RowPitch as usize;
            let rows = h as usize * 3 / 2;
            let done = give(Ready {
                width: w as usize,
                height: h as usize,
                row,
                bytes: std::slice::from_raw_parts(
                    map.pData.cast::<u8>(),
                    row * (rows - 1) + w as usize,
                ),
            });
            c.Unmap(staging, 0);
            Ok(Some(done))
        }
    }
}

/// A usual texture that is drawn and read.
fn plain((width, height): (u32, u32), format: DXGI_FORMAT) -> D3D11_TEXTURE2D_DESC {
    D3D11_TEXTURE2D_DESC {
        Width: width,
        Height: height,
        MipLevels: 1,
        ArraySize: 1,
        Format: format,
        SampleDesc: DXGI_SAMPLE_DESC {
            Count: 1,
            Quality: 0,
        },
        Usage: D3D11_USAGE_DEFAULT,
        BindFlags: (D3D11_BIND_SHADER_RESOURCE.0 | D3D11_BIND_RENDER_TARGET.0) as u32,
        CPUAccessFlags: 0,
        MiscFlags: 0,
    }
}
