//! Hides the cursor of this computer while somebody else controls it. Some computers have no cursor
//! of the video card, and Windows draws it right into the picture of the screen: no capture can
//! leave it out, only the system itself.
//!
//! All cursors of the system are replaced by empty ones. That is done by a helper, the same program
//! started with [`ARGUMENT`], without a window: it gives the cursors back when it is told to and
//! when the app is gone, however it has ended. While the owner uses the mouse, the cursor is there.

use std::io::{BufRead, Write};
use std::os::windows::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread::JoinHandle;
use std::time::Duration;

use windows::Win32::System::Threading::CREATE_NO_WINDOW;
use windows::Win32::UI::WindowsAndMessaging::{
    CreateCursor, OCR_APPSTARTING, OCR_CROSS, OCR_HAND, OCR_IBEAM, OCR_NO, OCR_NORMAL, OCR_SIZEALL,
    OCR_SIZENESW, OCR_SIZENS, OCR_SIZENWSE, OCR_SIZEWE, OCR_UP, OCR_WAIT, SPI_SETCURSORS,
    SYSTEM_CURSOR_ID, SetSystemCursor, SystemParametersInfoW,
};

use super::owner;

/// See `windows/runner/main.cpp`.
const ARGUMENT: &str = "--hide-cursor";

/// How often to look whether the owner has taken the mouse.
const LOOK: Duration = Duration::from_millis(30);

const ALL: [SYSTEM_CURSOR_ID; 14] = [
    OCR_NORMAL,
    OCR_IBEAM,
    OCR_WAIT,
    OCR_CROSS,
    OCR_UP,
    OCR_SIZENWSE,
    OCR_SIZENESW,
    OCR_SIZEWE,
    OCR_SIZENS,
    OCR_SIZEALL,
    OCR_NO,
    OCR_HAND,
    OCR_APPSTARTING,
    // An arrow with a question mark, `OCR_HELP`.
    SYSTEM_CURSOR_ID(32651),
];

/// Until it is dropped.
pub struct Hidden {
    stop: Arc<AtomicBool>,
    thread: Option<JoinHandle<()>>,
}

impl Hidden {
    pub fn new() -> Self {
        let stop = Arc::new(AtomicBool::new(false));
        let flag = stop.clone();
        let thread = std::thread::Builder::new()
            .name("hidden-cursor".into())
            .spawn(move || {
                if let Ok(helper) = start() {
                    keep(helper, &flag);
                }
            })
            .ok();
        Self { stop, thread }
    }
}

impl Drop for Hidden {
    fn drop(&mut self) {
        self.stop.store(true, Ordering::Relaxed);
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

fn start() -> std::io::Result<Child> {
    Command::new(std::env::current_exe()?)
        .arg(ARGUMENT)
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .creation_flags(CREATE_NO_WINDOW.0)
        .spawn()
}

fn keep(mut helper: Child, stop: &AtomicBool) {
    let mut input = helper.stdin.take();
    let mut told = None;
    while !stop.load(Ordering::Relaxed) {
        let hide = !owner::at_mouse();
        if told != Some(hide) {
            told = Some(hide);
            let done = input
                .as_mut()
                .is_some_and(|i| writeln!(i, "{}", u8::from(hide)).is_ok());
            if !done {
                break;
            }
        }
        std::thread::sleep(LOOK);
    }
    // The end of its input is the end of the helper.
    drop(input);
    let _ = helper.wait();
    // It may have been ended from outside before it gave them back.
    show();
}

fn hide() {
    // Nothing is drawn: the picture under it stays (`AND` of ones, `XOR` of zeros).
    let (and, xor) = ([0xFFu8; 128], [0u8; 128]);
    for id in ALL {
        // SAFETY: both masks are 32×32 bits; the system takes the cursor and destroys it itself.
        unsafe {
            if let Ok(empty) =
                CreateCursor(None, 0, 0, 32, 32, and.as_ptr().cast(), xor.as_ptr().cast())
            {
                let _ = SetSystemCursor(empty, id);
            }
        }
    }
}

/// The cursors the person has chosen in the settings of the system.
fn show() {
    // SAFETY: only makes the system read its own settings again.
    let _ = unsafe { SystemParametersInfoW(SPI_SETCURSORS, 0, None, Default::default()) };
}

/// The whole life of the helper. Called by the launcher (`windows/runner`).
#[unsafe(no_mangle)]
pub extern "C" fn koksha_hide_cursor() -> i32 {
    for line in std::io::stdin().lock().lines() {
        match line.as_deref().map(str::trim) {
            Ok("1") => hide(),
            Ok(_) => show(),
            Err(_) => break,
        }
    }
    show();
    0
}

#[cfg(test)]
mod tests {
    use super::*;
    use windows::Win32::UI::WindowsAndMessaging::{
        GetIconInfo, HICON, ICONINFO, IDC_ARROW, LoadCursorW,
    };

    /// Black pixels of the mask of the arrow: where it is drawn.
    fn drawn() -> bool {
        use windows::Win32::Graphics::Gdi::{DeleteObject, GetBitmapBits};
        // SAFETY: a shared cursor; the copies of its pictures are deleted.
        unsafe {
            let arrow = LoadCursorW(None, IDC_ARROW).expect("an arrow");
            let mut info = ICONINFO::default();
            GetIconInfo(HICON(arrow.0), &mut info).expect("its picture");
            let mut mask = [0xFFu8; 128];
            GetBitmapBits(info.hbmMask, 128, mask.as_mut_ptr().cast());
            let _ = DeleteObject(info.hbmMask.into());
            let _ = DeleteObject(info.hbmColor.into());
            mask.iter().any(|b| *b != 0xFF)
        }
    }

    #[test]
    #[ignore = "hides the cursor of this computer for a moment"]
    fn the_cursor_is_hidden_and_comes_back() {
        assert!(drawn());
        hide();
        let hidden = !drawn();
        show();
        assert!(hidden, "still there");
        assert!(drawn(), "has not come back");
    }
}
