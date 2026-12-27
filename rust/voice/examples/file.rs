//! `cargo run --release -p koksha-voice --features native --example file -- <none|usual|most> <in.f32> <out.f32>`:
//! a recording (48 kHz, one channel, f32) as if it came from a microphone. Prints the delay and the load.
//! `ORT_DYLIB_PATH`: the library of ONNX Runtime (`onnxruntime.dll`, `libonnxruntime.so`).

use std::time::Instant;

use koksha_voice::chain::Chain;
use koksha_voice::native::Native;
use koksha_voice::voice::Settings;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let [level, from, to] = &args[..] else {
        return Err("<none|usual|most> <in.f32> <out.f32>".into());
    };
    let settings = match level.as_str() {
        "none" => Settings::none(),
        "usual" => Settings::usual(),
        _ => Settings::most(),
    };
    let library = std::env::var("ORT_DYLIB_PATH")?;
    let mut nets = Native::new(library.as_ref())?;
    let mut chain = Chain::new(48_000, settings, None);
    let source: Vec<f32> = std::fs::read(from)?
        .as_chunks::<4>()
        .0
        .iter()
        .map(|b| f32::from_le_bytes([b[0], b[1], b[2], b[3]]))
        .collect();
    let late = (chain.delay() * 48_000.0).round() as usize;
    let mut sound = source.clone();
    sound.resize((source.len() + late).next_multiple_of(480), 0.0);
    let mut times = Vec::new();
    for piece in sound.chunks_mut(480) {
        let start = Instant::now();
        chain.process(piece, &mut nets);
        times.push(start.elapsed().as_secs_f64() * 1e3);
    }
    let all: f64 = times.iter().sum();
    times.sort_by(f64::total_cmp);
    println!(
        "{level}: delay {:.0} ms, load {:.1}% of a core, a piece of 10 ms takes {:.2} ms, the longest {:.1} ms, DPDFNet worked {:.0}% of the time",
        chain.delay() * 1e3,
        all / times.len() as f64 * 10.0,
        times[times.len() / 2],
        times[times.len() - 1],
        chain.worked() as f64 / times.len() as f64 * 100.0,
    );
    if let Some(error) = &nets.failed {
        return Err(error.clone().into());
    }
    let out: Vec<u8> = sound[late..late + source.len()]
        .iter()
        .flat_map(|x| x.to_le_bytes())
        .collect();
    Ok(std::fs::write(to, out)?)
}
