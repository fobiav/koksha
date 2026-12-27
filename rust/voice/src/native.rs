//! The networks run by ONNX Runtime (DPDFNet) and by the C code of Opus (BBWENet).

use std::ffi::c_void;
use std::path::Path;
use std::sync::Mutex;

use ort::environment::Environment;
use ort::session::Session;
use ort::value::TensorRef;

use crate::chain::Nets;
use crate::clean::STATE;
use crate::listen::HOP;
use crate::spectrum::NUMBERS;

unsafe extern "C" {
    fn bbwenet_new() -> *mut c_void;
    fn bbwenet_run(net: *mut c_void, narrow: *const i16, wide: *mut i16);
    fn bbwenet_free(net: *mut c_void);
}

/// DPDFNet-2 of Ceva for 48 kHz (`dpdfnet2_48khz_hr.onnx` of DPDFNet 0.6.0, unchanged).
const MODEL: &[u8] = include_bytes!("../models/dpdfnet2.onnx");

pub struct Native {
    clean: Session,
    wide: *mut c_void,
    /// The first error of the network: from then on the sound goes through as it is.
    pub failed: Option<String>,
}

// SAFETY: the C state has no owner thread; it is used by one thread at a time through `&mut`.
unsafe impl Send for Native {}

/// There can be only one in a process, also after it is gone, so it stays.
fn environment(library: &Path) -> Result<Environment, Box<dyn std::error::Error>> {
    static ENVIRONMENT: Mutex<Option<Environment>> = Mutex::new(None);

    let mut kept = ENVIRONMENT.lock().unwrap_or_else(|e| e.into_inner());
    if let Some(environment) = &*kept {
        return Ok(environment.clone());
    }
    let environment = ort::init_from(library)?
        .with_name("koksha")
        .with_telemetry(false)
        .build()?;
    Ok(kept.insert(environment).clone())
}

impl Native {
    /// `library`: ONNX Runtime 1.24 or newer (`onnxruntime.dll`, `.so`, `.dylib`). Takes a part of a
    /// second: not in the thread of the sound.
    pub fn new(library: &Path) -> Result<Self, Box<dyn std::error::Error>> {
        let environment = environment(library)?;
        // One thread: the work is small, and more of them only disturb the others.
        let clean = Session::builder(&environment)?
            .with_intra_threads(1)?
            .with_inter_threads(1)?
            .commit_from_memory(MODEL)?;
        // SAFETY: gives a null pointer if there is no memory.
        let wide = unsafe { bbwenet_new() };
        if wide.is_null() {
            return Err("BBWENet has not started".into());
        }
        Ok(Self {
            clean,
            wide,
            failed: None,
        })
    }

    fn run(&mut self, spec: &mut [f32; NUMBERS], state: &mut [f32]) -> ort::Result<()> {
        let input = TensorRef::from_array_view(([1usize, 1, HOP + 1, 2], &spec[..]))?;
        let before = TensorRef::from_array_view(([STATE], &*state))?;
        let out = self
            .clean
            .run(ort::inputs!["spec" => input, "state_in" => before])?;
        let (_, numbers) = out["spec_e"].try_extract_tensor::<f32>()?;
        let (_, after) = out["state_out"].try_extract_tensor::<f32>()?;
        spec.copy_from_slice(numbers);
        state.copy_from_slice(after);
        Ok(())
    }
}

impl Drop for Native {
    fn drop(&mut self) {
        // SAFETY: made by `bbwenet_new` and not freed yet.
        unsafe { bbwenet_free(self.wide) }
    }
}

impl Nets for Native {
    fn clean(&mut self, spec: &mut [f32; NUMBERS], state: &mut Vec<f32>) {
        if self.failed.is_none()
            && let Err(e) = self.run(spec, state)
        {
            self.failed = Some(e.to_string());
        }
    }

    fn wide(&mut self, narrow: &[i16; HOP / 3]) -> [i16; HOP] {
        let mut out = [0; HOP];
        // SAFETY: the sizes are those that the C code expects.
        unsafe { bbwenet_run(self.wide, narrow.as_ptr(), out.as_mut_ptr()) };
        out
    }
}
