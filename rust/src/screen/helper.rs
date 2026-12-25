//! The program that captures the screen, and what it says to the app.

use std::io::{BufRead, Write};
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

use windows::Win32::Foundation::{CloseHandle, HANDLE, INVALID_HANDLE_VALUE};
use windows::Win32::System::Memory::{
    CreateFileMappingW, FILE_MAP_ALL_ACCESS, MEMORY_MAPPED_VIEW_ADDRESS, MapViewOfFile,
    OpenFileMappingW, PAGE_READWRITE, UnmapViewOfFile,
};
use windows::core::{HSTRING, Result};

use super::duplicate::{Duplicate, Look};
use super::{Ready, Want, fit};

/// A still screen is sent again after this: a new viewer waits for a picture.
const STILL: Duration = Duration::from_millis(100);
/// The system has taken the screen away: how soon to ask again.
const AWAY: Duration = Duration::from_millis(100);

/// A line of the helper.
pub enum Told {
    /// A picture lies in its place of the memory; it took `spent` microseconds.
    Picture {
        place: usize,
        width: usize,
        height: usize,
        spent: u32,
    },
    Failed(String),
}

impl Told {
    pub fn parse(line: &str) -> Option<Self> {
        if let Some(why) = line.strip_prefix("failed ") {
            return Some(Self::Failed(why.into()));
        }
        let mut words = line.strip_prefix("picture ")?.split(' ');
        let mut next = || words.next()?.parse::<u32>().ok();
        Some(Self::Picture {
            place: next()? as usize,
            width: next()? as usize,
            height: next()? as usize,
            spent: next()?,
        })
    }
}

/// Memory of both programs: places for pictures, used in turn. While the app reads one, the next go
/// to the others.
pub struct Memory {
    mapping: HANDLE,
    start: MEMORY_MAPPED_VIEW_ADDRESS,
    /// The size of a place.
    size: usize,
}

// SAFETY: the memory lives as long as the object and can be used from any thread.
unsafe impl Send for Memory {}

impl Memory {
    const PLACES: usize = 4;

    fn size(want: Want) -> usize {
        want.width as usize * want.height as usize * 3 / 2
    }

    pub fn create(name: &str, want: Want) -> Result<Self> {
        let size = Self::size(want);
        let all = (size * Self::PLACES) as u64;
        // SAFETY: new memory with a name of ours, only for this person.
        unsafe {
            let mapping = CreateFileMappingW(
                INVALID_HANDLE_VALUE,
                None,
                PAGE_READWRITE,
                (all >> 32) as u32,
                all as u32,
                &HSTRING::from(name),
            )?;
            Self::view(mapping, size)
        }
    }

    fn open(name: &str, want: Want) -> Result<Self> {
        // SAFETY: the app has made it for the same `want`.
        unsafe {
            let mapping = OpenFileMappingW(FILE_MAP_ALL_ACCESS.0, false, &HSTRING::from(name))?;
            Self::view(mapping, Self::size(want))
        }
    }

    /// # Safety
    /// `mapping` is an own open mapping with [`Self::PLACES`] places of this size.
    unsafe fn view(mapping: HANDLE, size: usize) -> Result<Self> {
        // SAFETY: see above; the handle is closed with the object.
        unsafe {
            let start = MapViewOfFile(mapping, FILE_MAP_ALL_ACCESS, 0, 0, size * Self::PLACES);
            if start.Value.is_null() {
                let error = windows::core::Error::from_thread();
                let _ = CloseHandle(mapping);
                return Err(error);
            }
            Ok(Self {
                mapping,
                start,
                size,
            })
        }
    }

    /// A picture with rows as long as it is wide.
    pub fn picture(&self, place: usize, width: usize, height: usize) -> Option<&[u8]> {
        let len = width.checked_mul(height)?.checked_mul(3)? / 2;
        if place >= Self::PLACES || len == 0 || len > self.size {
            return None;
        }
        // SAFETY: within the memory, and the helper writes to the other places now.
        unsafe {
            let start = self.start.Value.cast::<u8>().add(place * self.size);
            Some(std::slice::from_raw_parts(start, len))
        }
    }

    fn put(&self, place: usize, picture: &Ready) -> bool {
        let (w, rows) = (picture.width, picture.height * 3 / 2);
        if place >= Self::PLACES || w * rows > self.size {
            return false;
        }
        // SAFETY: within the memory, see the check.
        unsafe {
            let start = self.start.Value.cast::<u8>().add(place * self.size);
            for y in 0..rows {
                let row = &picture.bytes[y * picture.row..][..w];
                std::ptr::copy_nonoverlapping(row.as_ptr(), start.add(y * w), w);
            }
        }
        true
    }
}

impl Drop for Memory {
    fn drop(&mut self) {
        // SAFETY: nobody uses the memory after its object.
        unsafe {
            let _ = UnmapViewOfFile(self.start);
            let _ = CloseHandle(self.mapping);
        }
    }
}

fn say(line: &str) -> bool {
    let mut out = std::io::stdout().lock();
    writeln!(out, "{line}").and_then(|()| out.flush()).is_ok()
}

/// The whole life of the helper. Called by the launcher (`windows/runner`).
#[unsafe(no_mangle)]
pub extern "C" fn koksha_capture_screen() -> i32 {
    let mut arguments = std::env::args().skip(2);
    let (Some(want), Some(name)) = (Want::parse(&mut arguments), arguments.next()) else {
        return 1;
    };
    let cursor = Arc::new(AtomicBool::new(want.cursor));
    let shown = cursor.clone();
    // The app has closed or has ended in any other way: there is nobody to work for.
    std::thread::spawn(move || {
        for line in std::io::stdin().lock().lines() {
            let Ok(line) = line else { break };
            shown.store(line.trim() != "0", Ordering::Relaxed);
        }
        std::process::exit(0);
    });
    match capture(want, &name, &cursor) {
        Ok(()) => 0,
        Err(e) => {
            say(&format!("failed {}", e.to_string().replace('\n', " ")));
            1
        }
    }
}

fn capture(want: Want, name: &str, shown: &AtomicBool) -> Result<()> {
    let memory = Memory::open(name, want)?;
    let mut screen = Duplicate::open(want.screen)?;
    let period = Duration::from_secs(1) / want.fps.clamp(1, 240);
    let mut due = Instant::now();
    let mut sent = Instant::now();
    let mut cursor = want.cursor;
    let mut place = 0;
    let mut spent = 0.0;
    loop {
        std::thread::sleep(due.saturating_duration_since(Instant::now()));
        let still = (sent + STILL).saturating_duration_since(Instant::now());
        // Everything that has changed since the last picture comes as one: the extra pictures of a
        // fast screen cost nothing.
        let changed = match screen.look(still.as_millis() as u32) {
            Ok(Look::Changed) => true,
            Ok(Look::Same) => false,
            Err(_) => {
                std::thread::sleep(AWAY);
                false
            }
        };
        let now_shown = shown.load(Ordering::Relaxed);
        if !changed && now_shown == cursor && sent.elapsed() < STILL {
            continue;
        }
        cursor = now_shown;
        let begun = Instant::now();
        // The speed is kept on average, and a long pause is not caught up with.
        due = (due + period).max(begun.checked_sub(period).unwrap_or(begun));
        sent = begun;
        let size = fit(screen.seen(), (want.width, want.height));
        let pointer = if cursor { screen.pointer } else { None };
        let put = screen
            .painter
            .paint(size, screen.turn, pointer, |p| memory.put(place, &p))?;
        if put != Some(true) {
            // Nothing has been shown yet.
            continue;
        }
        let ms = begun.elapsed().as_secs_f64() * 1000.0;
        spent += (ms - spent) * if spent == 0.0 { 1.0 } else { 0.05 };
        let (width, height) = size;
        let micro = (spent * 1000.0) as u32;
        if !say(&format!("picture {place} {width} {height} {micro}")) {
            return Ok(());
        }
        place = (place + 1) % Memory::PLACES;
    }
}
