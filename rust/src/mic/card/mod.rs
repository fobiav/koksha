//! A microphone and headphones of the system for the test: one channel, 48 kHz, `f32`. An empty or a
//! missing device means the usual one.

#[cfg(target_os = "linux")]
mod linux;
#[cfg(windows)]
mod windows;

#[cfg(target_os = "linux")]
pub use linux::{Input, Output};
#[cfg(windows)]
pub use windows::{Input, Output};
