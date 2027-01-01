//! Remote control: input of a call participant whom the sharer allowed to control, into the shared
//! screen or window.
//!
//! Coordinates come as fractions (0…1) of the shared source, keys as USB HID codes (like
//! `PhysicalKeyboardKey.usbHidUsage` in Flutter) and are turned into scan codes, so the two people
//! may have different layouts. Protection: input never reaches windows of this app; if the person
//! at the computer moves the mouse, the input goes silent for a second; windows of the system take
//! it only when that person has opened them ([`system`]); when control ends, all pressed buttons and keys are released. Windows only so far (`windows.rs`).
//!
//! The input is sent to the system by a thread of its own: neither the drawing of the interface nor
//! a slow system makes the controller wait. It comes past the interface too, if it can ([`line`]).

use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use std::sync::{Arc, Condvar, Mutex, MutexGuard};
use std::thread::JoinHandle;
use std::time::Instant;

#[cfg(windows)]
mod hidden;
mod line;
#[cfg(windows)]
mod owner;
mod system;
#[cfg(windows)]
pub(crate) mod windows;

pub use line::Trip;
use line::{Receiver, Sender};
pub use system::{ClosedWindow, SystemWindow};
use system::{Gate, Open};

use crate::error::CoreResult;

/// Mouse button.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Button {
    Left,
    Right,
    Middle,
}

impl Button {
    /// As in the messages: 0 left, 1 right, 2 middle.
    pub fn from_number(n: u8) -> Option<Self> {
        match n {
            0 => Some(Self::Left),
            1 => Some(Self::Right),
            2 => Some(Self::Middle),
            _ => None,
        }
    }
}

/// What is shared: a screen by its WebRTC number or a window by HWND.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Target {
    Screen(i64),
    Window(isize),
}

impl Target {
    /// From the `id` of the source (flutter_webrtc: a window has its HWND as a number, a screen its
    /// number).
    pub fn parse(source_id: &str, window: bool) -> Option<Self> {
        if window {
            source_id
                .parse::<isize>()
                .ok()
                .filter(|h| *h != 0)
                .map(Target::Window)
        } else {
            Some(Target::Screen(source_id.parse().unwrap_or(-1)))
        }
    }
}

/// What the system cursor looks like now; what it means is the same on every system.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CursorShape {
    /// Hidden by the program under it, or outside the shared source.
    None,
    Arrow,
    Hand,
    Text,
    Wait,
    Progress,
    Cross,
    Move,
    LeftRight,
    UpDown,
    /// From the upper left corner to the lower right one.
    Diagonal,
    /// From the upper right corner to the lower left one.
    AntiDiagonal,
    Forbidden,
    Help,
}

/// The cursor over the shared source.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Cursor {
    /// Fractions of the source.
    pub x: f64,
    pub y: f64,
    pub shape: CursorShape,
    /// The person at the computer is moving it, not the controller.
    pub own: bool,
}

/// What the controller has asked for.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Work {
    Move(f64, f64),
    Button(Button, bool),
    Wheel(i32),
    Key(u16, bool),
    /// Everything pressed.
    Release,
}

/// Input that waits for its turn.
#[derive(Default)]
struct Queue {
    /// Each with the time when it came.
    works: VecDeque<(Instant, Work)>,
    over: bool,
    /// For the journal: how many movements came and how many of them were already out of date.
    moves: u32,
    skipped: u32,
}

impl Queue {
    /// Of movements one after another only the last one matters: however slow the computer is,
    /// the cursor is never behind the controller by more than one of them.
    fn add(&mut self, work: Work) {
        if let Work::Move(..) = work {
            self.moves += 1;
            if let Some(last @ (_, Work::Move(..))) = self.works.back_mut() {
                self.skipped += 1;
                *last = (Instant::now(), work);
                return;
            }
        }
        self.works.push_back((Instant::now(), work));
    }
}

/// Between the interface and the thread that sends the input to the system.
#[derive(Default)]
struct Shared {
    queue: Mutex<Queue>,
    came: Condvar,
    /// The last asked point is over a window of this app: the cursor did not go there, and a press
    /// must not land where it stayed.
    #[cfg_attr(not(windows), allow(dead_code))]
    blocked: AtomicBool,
    /// What the owner has forbidden.
    no_mouse: AtomicBool,
    no_keys: AtomicBool,
    /// Windows of the system.
    gate: Mutex<Gate>,
    /// The longest work since the last question, microseconds.
    slowest: AtomicU32,
    /// From the coming of a work to its end, usual for the last ones, microseconds.
    delay: AtomicU32,
}

impl Shared {
    fn add(&self, work: Work) {
        let forbidden = match work {
            Work::Move(..) | Work::Button(_, true) | Work::Wheel(_) => &self.no_mouse,
            Work::Key(_, true) => &self.no_keys,
            // What was pressed before has to be released.
            Work::Button(_, false) | Work::Key(_, false) | Work::Release => {
                return self.put(work);
            }
        };
        if !forbidden.load(Ordering::Relaxed) {
            self.put(work);
        }
    }

    fn put(&self, work: Work) {
        lock(&self.queue).add(work);
        self.came.notify_one();
    }

    /// Waits for the next work; `None`: control is over.
    #[cfg_attr(not(windows), allow(dead_code))]
    fn next(&self) -> Option<(Instant, Work)> {
        let mut queue = self
            .came
            .wait_while(lock(&self.queue), |q| q.works.is_empty() && !q.over)
            .unwrap_or_else(|e| e.into_inner());
        if queue.over {
            return None;
        }
        queue.works.pop_front()
    }

    /// A work that came at `came` has just been done.
    #[cfg_attr(not(windows), allow(dead_code))]
    fn done(&self, came: Instant) {
        let now = came.elapsed().as_micros().min(10_000_000) as u32;
        let usual = match self.delay.load(Ordering::Relaxed) {
            0 => now,
            before => (before * 7 + now) / 8,
        };
        self.delay.store(usual.max(1), Ordering::Relaxed);
    }
}

struct State {
    shared: Arc<Shared>,
    thread: Option<JoinHandle<()>>,
    #[cfg(windows)]
    eye: windows::Eye,
    #[cfg(windows)]
    hidden: Option<hidden::Hidden>,
}

static STATE: Mutex<Option<State>> = Mutex::new(None);

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

/// Whether this system can accept someone's input.
pub fn supported() -> bool {
    cfg!(windows)
}

/// Start accepting input for the shared source. Returns its size in pixels (the controller needs
/// the proportions), `None` if there is no source.
pub fn begin(source_id: &str, window: bool) -> Option<(u32, u32)> {
    let target = Target::parse(source_id, window)?;
    let size = size_of_target(&target)?;
    end();
    let shared = Arc::new(Shared::default());
    #[cfg(windows)]
    owner::watch(true);
    #[cfg(windows)]
    let thread = {
        let shared = shared.clone();
        std::thread::Builder::new()
            .name("remote-input".into())
            .spawn(move || windows::Injector::new(target).work(&shared))
            .ok()?
    };
    *lock(&STATE) = Some(State {
        shared,
        #[cfg(windows)]
        thread: Some(thread),
        #[cfg(not(windows))]
        thread: None,
        #[cfg(windows)]
        eye: windows::Eye::new(target),
        #[cfg(windows)]
        hidden: None,
    });
    Some(size)
}

/// Size of a screen or window in pixels without starting control.
pub fn source_size(source_id: &str, window: bool) -> Option<(u32, u32)> {
    size_of_target(&Target::parse(source_id, window)?)
}

#[cfg(windows)]
fn size_of_target(target: &Target) -> Option<(u32, u32)> {
    let r = windows::rect(target)?;
    Some((
        (r.right - r.left).max(1) as u32,
        (r.bottom - r.top).max(1) as u32,
    ))
}

#[cfg(not(windows))]
fn size_of_target(_target: &Target) -> Option<(u32, u32)> {
    None
}

/// Finish: release everything pressed and accept nothing more.
pub fn end() {
    drop(lock(&RECEIVER).take());
    #[cfg(windows)]
    owner::watch(false);
    let Some(s) = lock(&STATE).take() else { return };
    lock(&s.shared.queue).over = true;
    s.shared.came.notify_one();
    if let Some(thread) = s.thread {
        let _ = thread.join();
    }
}

/// Hides the cursor of the whole system until [`end`]; while the owner moves the mouse, it is there.
pub fn hide_cursor(on: bool) {
    #[cfg(windows)]
    if let Some(s) = lock(&STATE).as_mut()
        && s.hidden.is_some() != on
    {
        s.hidden = on.then(hidden::Hidden::new);
    }
    #[cfg(not(windows))]
    let _ = on;
}

/// What the controller may use from now on.
pub fn permit(mouse: bool, keyboard: bool) {
    if let Some(s) = lock(&STATE).as_ref() {
        s.shared.no_mouse.store(!mouse, Ordering::Relaxed);
        s.shared.no_keys.store(!keyboard, Ordering::Relaxed);
        s.shared.add(Work::Release);
    }
}

/// Windows of the system for the controller: none, this one, or all of them until [`end`]. Whatever
/// is pressed is released.
pub fn open_system(all: bool, one: Option<ClosedWindow>) {
    if let Some(s) = lock(&STATE).as_ref() {
        lock(&s.shared.gate).open = match one {
            _ if all => Open::All,
            Some(one) => Open::One(one),
            None => Open::Nothing,
        };
        s.shared.add(Work::Release);
    }
}

/// The closed window that has not taken the controller's input since the last question.
pub fn closed() -> Option<ClosedWindow> {
    lock(&lock(&STATE).as_ref()?.shared.gate).take()
}

/// The two ends of the line: of what I control and of who controls me.
static SENDER: Mutex<Option<Sender>> = Mutex::new(None);
static RECEIVER: Mutex<Option<Receiver>> = Mutex::new(None);

/// Begins a line to the computer I control; the description is for its [`line_answer`].
pub async fn line_offer(stun: Vec<String>) -> CoreResult<String> {
    let sender = Sender::new(stun).await?;
    let sdp = sender.sdp.clone();
    *lock(&SENDER) = Some(sender);
    Ok(sdp)
}

pub fn line_accept(sdp: String) {
    if let Some(s) = lock(&SENDER).as_mut() {
        s.accept(sdp);
    }
}

/// Lets the one who controls this computer use a line; lives until [`end`].
pub async fn line_answer(offer: String, stun: Vec<String>) -> CoreResult<String> {
    let receiver = Receiver::new(offer, stun, add).await?;
    let sdp = receiver.sdp.clone();
    *lock(&RECEIVER) = Some(receiver);
    Ok(sdp)
}

pub fn line_up() -> bool {
    lock(&SENDER).as_ref().is_some_and(Sender::up)
}

/// `false`: there is no line, the message has to go another way.
pub fn line_send(message: String, movement: bool) -> bool {
    lock(&SENDER)
        .as_ref()
        .is_some_and(|s| s.send(&message, movement))
}

pub fn line_trip() -> Option<Trip> {
    lock(&SENDER).as_ref()?.trip()
}

pub fn line_close() {
    drop(lock(&SENDER).take());
}

/// The owner pressed Esc twice (or Ctrl+Alt+Esc): time to take control back.
pub fn stop_pressed() -> bool {
    #[cfg(windows)]
    {
        owner::take()
    }
    #[cfg(not(windows))]
    {
        false
    }
}

/// Where the cursor is and what it looks like; `None` when nobody controls or the source is gone.
pub fn cursor() -> Option<Cursor> {
    let mut guard = lock(&STATE);
    let s = guard.as_mut()?;
    #[cfg(windows)]
    return s.eye.look(s.shared.blocked.load(Ordering::Relaxed));
    #[cfg(not(windows))]
    {
        let _ = s;
        None
    }
}

/// What has happened since the last question, for the journal; empty: nothing.
pub fn journal() -> String {
    let guard = lock(&STATE);
    let Some(s) = guard.as_ref() else {
        return String::new();
    };
    let (moves, skipped) = {
        let mut q = lock(&s.shared.queue);
        (std::mem::take(&mut q.moves), std::mem::take(&mut q.skipped))
    };
    let slowest = f64::from(s.shared.slowest.swap(0, Ordering::Relaxed)) / 1000.0;
    #[cfg(windows)]
    let taken = owner::taken();
    #[cfg(not(windows))]
    let taken = 0;
    if moves == 0 && taken == 0 {
        return String::new();
    }
    format!(
        "{moves} movements, {skipped} out of date, the slowest {slowest:.1} ms, the owner took the mouse {taken} times"
    )
}

/// How long the input waits and is being done here, ms; `None` until something has been done.
pub fn delay() -> Option<f64> {
    match lock(&STATE).as_ref()?.shared.delay.load(Ordering::Relaxed) {
        0 => None,
        us => Some(f64::from(us) / 1000.0),
    }
}

fn add(work: Work) {
    if let Some(s) = lock(&STATE).as_ref() {
        s.shared.add(work);
    }
}

/// Cursor to a point (fractions of the source).
pub fn move_to(x: f64, y: f64) {
    add(Work::Move(x, y));
}

pub fn button(button: Button, down: bool) {
    add(Work::Button(button, down));
}

/// Wheel: clicks, up is positive.
pub fn wheel(notches: i32) {
    add(Work::Wheel(notches));
}

/// A key by its USB HID code.
pub fn key(hid: u32, down: bool) {
    if let Some(scan) = scan_code(hid) {
        add(Work::Key(scan, down));
    }
}

/// Which keys (USB HID codes) are held now, in any program. Nothing is intercepted.
pub fn keys_down(hids: &[u32]) -> Vec<bool> {
    hids.iter()
        .map(|hid| scan_code(*hid).is_some_and(key_down))
        .collect()
}

#[cfg(windows)]
fn key_down(scan: u16) -> bool {
    windows::key_down(scan)
}

#[cfg(not(windows))]
fn key_down(_scan: u16) -> bool {
    false
}

/// USB HID code (page 7, keyboard) → set 1 scan code; high byte `0xE0` marks an extended key.
pub fn scan_code(hid: u32) -> Option<u16> {
    if hid >> 16 != 0x07 {
        return None;
    }
    const LETTERS: [u16; 26] = [
        0x1E, 0x30, 0x2E, 0x20, 0x12, 0x21, 0x22, 0x23, 0x17, 0x24, 0x25, 0x26, 0x32, 0x31, 0x18,
        0x19, 0x10, 0x13, 0x1F, 0x14, 0x16, 0x2F, 0x11, 0x2D, 0x15, 0x2C,
    ];
    const KEYPAD_DIGITS: [u16; 9] = [0x4F, 0x50, 0x51, 0x4B, 0x4C, 0x4D, 0x47, 0x48, 0x49];
    let u = (hid & 0xFFFF) as u16;
    Some(match u {
        0x04..=0x1D => LETTERS[usize::from(u - 0x04)],
        0x1E..=0x27 => u - 0x1E + 0x02, // 1…9, 0
        0x28 => 0x1C,                   // Enter
        0x29 => 0x01,                   // Esc
        0x2A => 0x0E,                   // Backspace
        0x2B => 0x0F,                   // Tab
        0x2C => 0x39,                   // space
        0x2D => 0x0C,
        0x2E => 0x0D,
        0x2F => 0x1A,
        0x30 => 0x1B,
        0x31 => 0x2B,
        0x33 => 0x27,
        0x34 => 0x28,
        0x35 => 0x29,
        0x36 => 0x33,
        0x37 => 0x34,
        0x38 => 0x35,
        0x39 => 0x3A,                   // Caps Lock
        0x3A..=0x43 => u - 0x3A + 0x3B, // F1…F10
        0x44 => 0x57,
        0x45 => 0x58,
        0x46 => 0xE037, // Print Screen
        0x47 => 0x46,   // Scroll Lock
        0x49 => 0xE052, // Insert
        0x4A => 0xE047, // Home
        0x4B => 0xE049, // Page Up
        0x4C => 0xE053, // Delete
        0x4D => 0xE04F, // End
        0x4E => 0xE051, // Page Down
        0x4F => 0xE04D, // →
        0x50 => 0xE04B, // ←
        0x51 => 0xE050, // ↓
        0x52 => 0xE048, // ↑
        0x53 => 0x45,   // Num Lock
        0x54 => 0xE035,
        0x55 => 0x37,
        0x56 => 0x4A,
        0x57 => 0x4E,
        0x58 => 0xE01C, // numpad Enter
        0x59..=0x61 => KEYPAD_DIGITS[usize::from(u - 0x59)],
        0x62 => 0x52,
        0x63 => 0x53,
        0x64 => 0x56,
        0x65 => 0xE05D, // menu
        0xE0 => 0x1D,   // left Ctrl
        0xE1 => 0x2A,   // left Shift
        0xE2 => 0x38,   // left Alt
        0xE3 => 0xE05B, // left Win
        0xE4 => 0xE01D, // right Ctrl
        0xE5 => 0x36,   // right Shift
        0xE6 => 0xE038, // right Alt
        0xE7 => 0xE05C, // right Win
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hid_to_scan_codes() {
        assert_eq!(scan_code(0x0007_0004), Some(0x1E)); // A
        assert_eq!(scan_code(0x0007_001D), Some(0x2C)); // Z
        assert_eq!(scan_code(0x0007_0027), Some(0x0B)); // 0
        assert_eq!(scan_code(0x0007_0045), Some(0x58)); // F12
        assert_eq!(scan_code(0x0007_0052), Some(0xE048)); // ↑
        assert_eq!(scan_code(0x0007_0062), Some(0x52)); // numpad 0
        assert_eq!(scan_code(0x0007_00E6), Some(0xE038)); // right Alt
        assert_eq!(scan_code(0x000C_00E9), None); // media keys are not the keyboard
    }

    #[test]
    fn targets_from_source_ids() {
        assert_eq!(Target::parse("131234", true), Some(Target::Window(131234)));
        assert_eq!(Target::parse("0", true), None);
        assert_eq!(Target::parse("1", false), Some(Target::Screen(1)));
        assert_eq!(Target::parse("screen:0:0", false), Some(Target::Screen(-1)));
    }

    #[test]
    fn no_input_without_begin() {
        end();
        key(0x0007_0004, true);
        button(Button::Left, true);
        assert!(lock(&STATE).is_none());
    }

    #[test]
    fn only_the_last_movement_waits() {
        let mut q = Queue::default();
        q.add(Work::Move(0.1, 0.1));
        q.add(Work::Move(0.2, 0.2));
        q.add(Work::Button(Button::Left, true));
        q.add(Work::Move(0.3, 0.3));
        q.add(Work::Move(0.4, 0.4));
        assert_eq!(
            q.works.iter().map(|(_, w)| *w).collect::<Vec<_>>(),
            [
                Work::Move(0.2, 0.2),
                Work::Button(Button::Left, true),
                Work::Move(0.4, 0.4)
            ]
        );
        assert_eq!((q.moves, q.skipped), (4, 2));
    }
}
