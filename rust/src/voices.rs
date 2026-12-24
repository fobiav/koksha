//! Who is speaking in a call. WebRTC reports the volume of a voice late (it averages 100 ms and
//! collects the reports for a while), so on Windows the sound itself is listened to: of the others
//! as it is played, the own one as it leaves the microphone processing.

/// Listen to these voice tracks (by `id`), forget the rest.
#[cfg_attr(not(windows), allow(unused_variables))]
pub fn watch(tracks: &[String]) {
    #[cfg(windows)]
    system::watch(tracks);
}

/// The loudest sample (0…1) of every watched track since the last call, in the order of
/// [`watch`]; `None`: this one cannot be listened to.
pub fn levels() -> Vec<Option<f32>> {
    #[cfg(windows)]
    return system::levels();
    #[cfg(not(windows))]
    Vec::new()
}

/// The same for the own microphone in a call; `None`: the processing is not attached.
pub fn own_level() -> Option<f32> {
    #[cfg(windows)]
    return crate::mic::call_level();
    #[cfg(not(windows))]
    None
}

#[cfg(windows)]
mod system {
    use std::sync::atomic::{AtomicU32, Ordering};
    use std::sync::{Arc, Mutex, PoisonError};

    use crate::plugin::{self, SoundTap};

    struct Voice {
        track: String,
        peak: Arc<AtomicU32>,
        /// `None`: there is no such track.
        _tap: Option<SoundTap>,
    }

    static VOICES: Mutex<Vec<Voice>> = Mutex::new(Vec::new());

    pub fn watch(tracks: &[String]) {
        let mut voices = VOICES.lock().unwrap_or_else(PoisonError::into_inner);
        let mut old = std::mem::take(&mut *voices);
        for track in tracks {
            if let Some(i) = old.iter().position(|v| v.track == *track) {
                voices.push(old.swap_remove(i));
                continue;
            }
            let peak = Arc::new(AtomicU32::new(0));
            let to = peak.clone();
            let tap = plugin::track(track).map(|t| {
                SoundTap::new(t, move |pcm, _, _| {
                    let loudest = pcm.iter().map(|s| s.unsigned_abs()).max().unwrap_or(0);
                    to.fetch_max(loudest.into(), Ordering::Relaxed);
                })
            });
            voices.push(Voice {
                track: track.clone(),
                peak,
                _tap: tap,
            });
        }
    }

    pub fn levels() -> Vec<Option<f32>> {
        const FULL: f32 = 32_768.0;
        let voices = VOICES.lock().unwrap_or_else(PoisonError::into_inner);
        let level = |v: &Voice| {
            let peak = v.peak.swap(0, Ordering::Relaxed) as f32 / FULL;
            v._tap.is_some().then_some(peak)
        };
        voices.iter().map(level).collect()
    }
}
