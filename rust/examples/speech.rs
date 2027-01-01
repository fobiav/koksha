//! What is said in a voice message: `cargo run --example speech -- <folder of the model> <file.m4a>…`.
//! The model is downloaded into the folder when it is not there.

use std::path::Path;

use koksha_core::speech::{model, text, wave};

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut args = std::env::args().skip(1);
    let dir = args.next().ok_or("no folder")?;
    let dir = Path::new(&dir);
    model::fetch(dir, |_| {}).await?;
    for file in args {
        let started = std::time::Instant::now();
        let said = text(file.as_ref(), dir, "ru")?;
        println!("{file}: {:?}\n{said}", started.elapsed());
        println!("{:?}", wave(file.as_ref(), 8)?);
    }
    Ok(())
}
