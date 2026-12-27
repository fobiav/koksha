//! The processing of the voice before it goes to a call. Start with [`chain::Chain`]; the levels "none",
//! "usual" and "most" are in [`voice::Settings`].

pub mod chain;
pub mod clean;
pub mod declip;
pub mod level;
pub mod limit;
pub mod listen;
pub mod mic;
#[cfg(feature = "native")]
pub mod native;
pub mod pitch;
pub mod plosive;
pub mod resample;
pub mod spectrum;
pub mod voice;
pub mod wide;
