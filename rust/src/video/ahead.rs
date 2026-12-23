//! Reading clips ahead: a separate thread decodes a few next frames, so display does not wait for
//! each frame.

use std::collections::VecDeque;
use std::sync::{Arc, Condvar, Mutex, MutexGuard, mpsc};

use super::{Frame, Info};

/// How many frames to keep ready.
const AHEAD: usize = 4;

/// Who reads frames (Media Foundation; a fake in tests).
pub trait Source {
    fn info(&self) -> Info;
    /// The next frame not earlier than `from_ms`; `None` when the clip has ended.
    fn next(&mut self, from_ms: i64) -> Option<Frame>;
    fn seek(&mut self, ms: i64);
}

#[derive(Default)]
struct State {
    ready: VecDeque<Frame>,
    /// Frames before this time are no longer needed.
    from: i64,
    /// Asked to seek here.
    seek: Option<i64>,
    /// Grows with every seek: the previous wait for a frame ends.
    generation: u64,
    ended: bool,
    closed: bool,
}

#[derive(Default)]
struct Shared {
    state: Mutex<State>,
    changed: Condvar,
}

impl Shared {
    fn lock(&self) -> MutexGuard<'_, State> {
        self.state.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn wait<'a>(&self, guard: MutexGuard<'a, State>) -> MutexGuard<'a, State> {
        self.changed.wait(guard).unwrap_or_else(|e| e.into_inner())
    }
}

pub struct Ahead {
    info: Info,
    shared: Arc<Shared>,
}

impl Ahead {
    /// `open` is called in the reading thread: the source lives there too.
    pub fn start<S: Source>(open: impl FnOnce() -> Option<S> + Send + 'static) -> Option<Self> {
        let shared = Arc::new(Shared::default());
        let (tx, rx) = mpsc::channel();
        let mine = shared.clone();
        std::thread::Builder::new()
            .name("video".into())
            .spawn(move || {
                if let Some(mut source) = open()
                    && tx.send(source.info()).is_ok()
                {
                    read(&mut source, &mine);
                }
            })
            .ok()?;
        let info = rx.recv().ok()?;
        Some(Self { info, shared })
    }

    pub fn info(&self) -> Info {
        self.info
    }

    /// The next frame not earlier than `from_ms`; `None` if the clip ended or was rewound.
    pub fn next(&self, from_ms: i64) -> Option<Frame> {
        let mut s = self.shared.lock();
        let generation = s.generation;
        s.from = from_ms;
        loop {
            if s.generation != generation {
                return None;
            }
            while let Some(f) = s.ready.pop_front() {
                self.shared.changed.notify_all();
                if f.ts >= from_ms {
                    return Some(f);
                }
            }
            if s.ended || s.closed {
                return None;
            }
            s = self.shared.wait(s);
        }
    }

    pub fn seek(&self, ms: i64) {
        let mut s = self.shared.lock();
        s.ready.clear();
        s.seek = Some(ms);
        s.from = ms;
        s.generation += 1;
        s.ended = false;
        self.shared.changed.notify_all();
    }
}

impl Drop for Ahead {
    fn drop(&mut self) {
        self.shared.lock().closed = true;
        self.shared.changed.notify_all();
    }
}

fn read(source: &mut impl Source, shared: &Shared) {
    let mut s = shared.lock();
    loop {
        while !s.closed && s.seek.is_none() && (s.ended || s.ready.len() >= AHEAD) {
            s = shared.wait(s);
        }
        if s.closed {
            return;
        }
        let (seek, from, generation) = (s.seek.take(), s.from, s.generation);
        drop(s);
        if let Some(ms) = seek {
            source.seek(ms);
        }
        let frame = source.next(from);
        s = shared.lock();
        // Another place was asked for while reading: this frame is not needed.
        if s.generation != generation {
            continue;
        }
        match frame {
            Some(f) => s.ready.push_back(f),
            None => s.ended = true,
        }
        shared.changed.notify_all();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// 100 frames, 10 ms apart.
    struct Fake(i64);

    impl Source for Fake {
        fn info(&self) -> Info {
            Info {
                width: 1,
                height: 1,
                duration_ms: 1000,
            }
        }

        fn next(&mut self, from_ms: i64) -> Option<Frame> {
            self.0 = self.0.max((from_ms + 9) / 10);
            let ts = self.0 * 10;
            self.0 += 1;
            (ts < 1000).then(|| Frame {
                width: 1,
                height: 1,
                ts,
                bgra: vec![0; 4],
            })
        }

        fn seek(&mut self, ms: i64) {
            self.0 = ms / 10;
        }
    }

    #[test]
    fn frames_in_order_skip_seek_and_end() {
        let v = Ahead::start(|| Some(Fake(0))).expect("clip");
        assert_eq!(v.info().duration_ms, 1000);
        let ts = |from| v.next(from).map(|f| f.ts);
        assert_eq!((ts(0), ts(0)), (Some(0), Some(10)));
        assert_eq!(ts(505), Some(510), "late ones are skipped");
        v.seek(100);
        assert_eq!((ts(100), ts(100)), (Some(100), Some(110)), "back");
        assert_eq!((ts(990), ts(990)), (Some(990), None));
        v.seek(0);
        assert_eq!(ts(0), Some(0), "after the end, from the start again");
        assert!(Ahead::start(|| None::<Fake>).is_none());
    }
}
