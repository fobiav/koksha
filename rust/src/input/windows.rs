//! Input on Windows: everything by `SendInput` (keys by scan codes, the layout does not matter). The
//! cursor too: a cursor that is only put somewhere (`SetCursorPos`) is not a moving mouse for the
//! Start menu and other new windows of the system, nothing lights up under it there.

use std::collections::BTreeSet;
use std::mem::size_of;
use std::sync::atomic::Ordering;
use std::time::{Duration, Instant};

use windows::Win32::Foundation::{HWND, POINT, RECT};
use windows::Win32::Graphics::Dwm::{DWMWA_EXTENDED_FRAME_BOUNDS, DwmGetWindowAttribute};
use windows::Win32::Graphics::Gdi::{
    DEVMODEW, DISPLAY_DEVICEW, ENUM_CURRENT_SETTINGS, EnumDisplayDevicesW, EnumDisplaySettingsW,
};
use windows::Win32::System::Threading::{
    GetCurrentThread, SetThreadPriority, THREAD_PRIORITY_HIGHEST,
};
use windows::Win32::UI::Input::KeyboardAndMouse::{
    GetAsyncKeyState, INPUT, INPUT_0, INPUT_KEYBOARD, INPUT_MOUSE, KEYBD_EVENT_FLAGS, KEYBDINPUT,
    KEYEVENTF_EXTENDEDKEY, KEYEVENTF_KEYUP, KEYEVENTF_SCANCODE, MAPVK_VSC_TO_VK_EX,
    MOUSE_EVENT_FLAGS, MOUSEEVENTF_ABSOLUTE, MOUSEEVENTF_LEFTDOWN, MOUSEEVENTF_LEFTUP,
    MOUSEEVENTF_MIDDLEDOWN, MOUSEEVENTF_MIDDLEUP, MOUSEEVENTF_MOVE, MOUSEEVENTF_RIGHTDOWN,
    MOUSEEVENTF_RIGHTUP, MOUSEEVENTF_VIRTUALDESK, MOUSEEVENTF_WHEEL, MOUSEINPUT, MapVirtualKeyW,
    SendInput, VIRTUAL_KEY,
};
use windows::Win32::UI::WindowsAndMessaging::{
    CURSOR_SHOWING, CURSORINFO, FindWindowExW, GA_ROOT, GetAncestor, GetClassNameW, GetCursorInfo,
    GetCursorPos, GetForegroundWindow, GetSystemMetrics, GetWindowRect, GetWindowThreadProcessId,
    HCURSOR, IDC_APPSTARTING, IDC_CROSS, IDC_HAND, IDC_HELP, IDC_IBEAM, IDC_NO, IDC_SIZEALL,
    IDC_SIZENESW, IDC_SIZENS, IDC_SIZENWSE, IDC_SIZEWE, IDC_WAIT, IsWindow, LoadCursorW,
    SM_CXVIRTUALSCREEN, SM_CYVIRTUALSCREEN, SM_XVIRTUALSCREEN, SM_YVIRTUALSCREEN, SetCursorPos,
    WindowFromPoint,
};
use windows::core::{PCWSTR, w};

use super::system::{self, Open, Pass, WinKey};
use super::{
    Button, ClosedWindow, Cursor, CursorShape, Shared, SystemWindow, Target, Work, lock, owner,
};

/// Where the source is on the desktop. It rarely moves, and it is needed many times a second.
struct Area {
    target: Target,
    known: Option<(RECT, Instant)>,
}

impl Area {
    fn get(&mut self) -> Option<RECT> {
        let fresh = match self.target {
            Target::Window(_) => Duration::from_millis(300),
            Target::Screen(_) => Duration::from_secs(2),
        };
        if let Some((r, at)) = self.known
            && at.elapsed() < fresh
        {
            return Some(r);
        }
        let r = rect(&self.target)?;
        self.known = Some((r, Instant::now()));
        Some(r)
    }
}

/// This thread goes before those that draw.
pub fn hurry() {
    // SAFETY: a setting of this thread.
    let _ = unsafe { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_HIGHEST) };
}

/// Sends the input to the system; lives in its thread.
pub struct Injector {
    area: Area,
    blocked: bool,
    /// Only what was pressed through us is released.
    buttons: BTreeSet<Button>,
    keys: BTreeSet<u16>,
    win: WinKey,
}

/// Looks at the cursor for the controller and the viewers.
pub struct Eye(Area);

/// Rectangle of the target on the desktop (pixels).
pub fn rect(target: &Target) -> Option<RECT> {
    match target {
        Target::Window(hwnd) => {
            let hwnd = HWND(*hwnd as *mut _);
            // SAFETY: we check that the window is still alive; RECT is an ordinary structure.
            unsafe {
                if !IsWindow(Some(hwnd)).as_bool() {
                    return None;
                }
                let mut r = RECT::default();
                let dwm = DwmGetWindowAttribute(
                    hwnd,
                    DWMWA_EXTENDED_FRAME_BOUNDS,
                    (&raw mut r).cast(),
                    size_of::<RECT>() as u32,
                );
                if dwm.is_err() && GetWindowRect(hwnd, &mut r).is_err() {
                    return None;
                }
                Some(r)
            }
        }
        Target::Screen(index) => screen_rect(*index),
    }
}

/// A screen by its number as WebRTC counts it (order of `EnumDisplayDevices`); an unknown number
/// means the whole desktop.
fn screen_rect(index: i64) -> Option<RECT> {
    if index >= 0 {
        let mut device = DISPLAY_DEVICEW {
            cb: size_of::<DISPLAY_DEVICEW>() as u32,
            ..Default::default()
        };
        // SAFETY: structures with their size filled in, the device name comes from the system's
        // answer.
        unsafe {
            if EnumDisplayDevicesW(PCWSTR::null(), index as u32, &mut device, 0).as_bool() {
                let mut mode = DEVMODEW {
                    dmSize: size_of::<DEVMODEW>() as u16,
                    ..Default::default()
                };
                if EnumDisplaySettingsW(
                    PCWSTR(device.DeviceName.as_ptr()),
                    ENUM_CURRENT_SETTINGS,
                    &mut mode,
                )
                .as_bool()
                {
                    let pos = mode.Anonymous1.Anonymous2.dmPosition;
                    return Some(RECT {
                        left: pos.x,
                        top: pos.y,
                        right: pos.x + mode.dmPelsWidth as i32,
                        bottom: pos.y + mode.dmPelsHeight as i32,
                    });
                }
            }
        }
    }
    // SAFETY: only reads metrics.
    unsafe {
        let x = GetSystemMetrics(SM_XVIRTUALSCREEN);
        let y = GetSystemMetrics(SM_YVIRTUALSCREEN);
        Some(RECT {
            left: x,
            top: y,
            right: x + GetSystemMetrics(SM_CXVIRTUALSCREEN),
            bottom: y + GetSystemMetrics(SM_CYVIRTUALSCREEN),
        })
    }
}

/// The point belongs to a window of this app: foreign input is not allowed there (so that nobody
/// presses "Allow", "Stop" or "Hang up").
fn own_window_at(x: i32, y: i32) -> bool {
    // SAFETY: only asks the system about the window under the point.
    own_window(unsafe { WindowFromPoint(POINT { x, y }) })
}

/// The keyboard goes to a window of this app: there somebody else's typing would read and write
/// messages of the owner.
fn own_window_active() -> bool {
    // SAFETY: only asks the system about the active window.
    own_window(unsafe { GetForegroundWindow() })
}

fn own_window(hwnd: HWND) -> bool {
    if hwnd.0.is_null() {
        return false;
    }
    // SAFETY: only asks the system whose window it is.
    unsafe {
        let root = GetAncestor(hwnd, GA_ROOT);
        let mut pid = 0u32;
        GetWindowThreadProcessId(if root.0.is_null() { hwnd } else { root }, Some(&mut pid));
        pid == std::process::id()
    }
}

fn cursor() -> Option<(i32, i32)> {
    let mut p = POINT::default();
    // SAFETY: only reads the cursor position.
    unsafe { GetCursorPos(&mut p).ok().map(|()| (p.x, p.y)) }
}

/// Shape of the system cursor. Cursors drawn by programs themselves count as the arrow.
fn shape() -> CursorShape {
    let mut info = CURSORINFO {
        cbSize: size_of::<CURSORINFO>() as u32,
        ..Default::default()
    };
    // SAFETY: a structure with its size filled in.
    if unsafe { GetCursorInfo(&mut info) }.is_err() || info.flags.0 & CURSOR_SHOWING.0 == 0 {
        return CursorShape::None;
    }
    if info.hCursor.0.is_null() {
        return CursorShape::None;
    }
    [
        (IDC_HAND, CursorShape::Hand),
        (IDC_IBEAM, CursorShape::Text),
        (IDC_WAIT, CursorShape::Wait),
        (IDC_APPSTARTING, CursorShape::Progress),
        (IDC_CROSS, CursorShape::Cross),
        (IDC_SIZEALL, CursorShape::Move),
        (IDC_SIZEWE, CursorShape::LeftRight),
        (IDC_SIZENS, CursorShape::UpDown),
        (IDC_SIZENWSE, CursorShape::Diagonal),
        (IDC_SIZENESW, CursorShape::AntiDiagonal),
        (IDC_NO, CursorShape::Forbidden),
        (IDC_HELP, CursorShape::Help),
    ]
    .into_iter()
    .find(|(id, _)| {
        // SAFETY: a shared cursor of the system, it is not freed.
        unsafe { LoadCursorW(None, *id) }.is_ok_and(|c: HCURSOR| c == info.hCursor)
    })
    .map_or(CursorShape::Arrow, |(_, shape)| shape)
}

/// Whether a key is held now, by its scan code.
pub fn key_down(scan: u16) -> bool {
    // SAFETY: plain calls with values.
    unsafe {
        let vk = MapVirtualKeyW(u32::from(scan), MAPVK_VSC_TO_VK_EX);
        vk != 0 && GetAsyncKeyState(vk as i32) < 0
    }
}

fn send(inputs: &[INPUT]) {
    owner::sending();
    // SAFETY: an INPUT array with the right structure size.
    unsafe {
        SendInput(inputs, size_of::<INPUT>() as i32);
    }
}

/// Moves the mouse to a point of the desktop.
fn move_mouse(x: i32, y: i32) {
    // The system counts in 65536ths of the whole desktop and rounds down.
    let part = |v: i32, from: i32, size: i32| {
        let size = i64::from(size.max(1));
        ((i64::from(v - from) * 65_536 + size - 1) / size) as i32
    };
    // SAFETY: only reads metrics.
    let (dx, dy) = unsafe {
        (
            part(
                x,
                GetSystemMetrics(SM_XVIRTUALSCREEN),
                GetSystemMetrics(SM_CXVIRTUALSCREEN),
            ),
            part(
                y,
                GetSystemMetrics(SM_YVIRTUALSCREEN),
                GetSystemMetrics(SM_CYVIRTUALSCREEN),
            ),
        )
    };
    let mut input = mouse(
        MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK,
        0,
    );
    input.Anonymous.mi.dx = dx;
    input.Anonymous.mi.dy = dy;
    send(&[input]);
    // Over a window with higher rights the system does not take such input.
    if cursor().is_some_and(|(cx, cy)| (cx - x).abs() > 2 || (cy - y).abs() > 2) {
        // SAFETY: moves the cursor to a point of the desktop.
        let _ = unsafe { SetCursorPos(x, y) };
    }
}

fn mouse(flags: MOUSE_EVENT_FLAGS, data: i32) -> INPUT {
    INPUT {
        r#type: INPUT_MOUSE,
        Anonymous: INPUT_0 {
            mi: MOUSEINPUT {
                dx: 0,
                dy: 0,
                mouseData: data as u32,
                dwFlags: flags,
                time: 0,
                dwExtraInfo: owner::MARK,
            },
        },
    }
}

/// What a window is if it is one of those that are closed for the controller.
fn closed_window(hwnd: HWND) -> Option<ClosedWindow> {
    if hwnd.0.is_null() {
        return None;
    }
    // SAFETY: only asks the system about a window; the buffer is ours.
    let (root, class, combo) = unsafe {
        let root = GetAncestor(hwnd, GA_ROOT);
        let root = if root.0.is_null() { hwnd } else { root };
        let mut name = [0u16; 256];
        let len = GetClassNameW(root, &mut name).max(0) as usize;
        let combo = FindWindowExW(Some(root), None, w!("ComboBox"), None).is_ok();
        (root, String::from_utf16_lossy(&name[..len]), combo)
    };
    let (process, program) = crate::programs::of_window(root);
    Some(ClosedWindow {
        kind: system::kind(&program, &class, combo)?,
        handle: root.0 as i64,
        process,
    })
}

/// Whether the controller's input may go to a window.
fn open(hwnd: HWND, shared: &Shared) -> bool {
    closed_window(hwnd).is_none_or(|w| lock(&shared.gate).pass(w))
}

fn under_cursor_open(shared: &Shared) -> bool {
    // SAFETY: only asks the system about the window under the point.
    cursor().is_none_or(|(x, y)| open(unsafe { WindowFromPoint(POINT { x, y }) }, shared))
}

fn send_button(button: Button, down: bool) {
    let flags = match (button, down) {
        (Button::Left, true) => MOUSEEVENTF_LEFTDOWN,
        (Button::Left, false) => MOUSEEVENTF_LEFTUP,
        (Button::Right, true) => MOUSEEVENTF_RIGHTDOWN,
        (Button::Right, false) => MOUSEEVENTF_RIGHTUP,
        (Button::Middle, true) => MOUSEEVENTF_MIDDLEDOWN,
        (Button::Middle, false) => MOUSEEVENTF_MIDDLEUP,
    };
    send(&[mouse(flags, 0)]);
}

fn send_key(scan: u16, down: bool) {
    let mut flags = KEYEVENTF_SCANCODE;
    if scan & 0xFF00 == 0xE000 {
        flags |= KEYEVENTF_EXTENDEDKEY;
    }
    if !down {
        flags |= KEYEVENTF_KEYUP;
    }
    send(&[INPUT {
        r#type: INPUT_KEYBOARD,
        Anonymous: INPUT_0 {
            ki: KEYBDINPUT {
                wVk: VIRTUAL_KEY(0),
                wScan: scan & 0xFF,
                dwFlags: flags | KEYBD_EVENT_FLAGS(0),
                time: 0,
                dwExtraInfo: owner::MARK,
            },
        },
    }]);
}

impl Eye {
    pub fn new(target: Target) -> Self {
        Self(Area {
            target,
            known: None,
        })
    }

    /// The cursor as the controller and the viewers have to see it.
    pub fn look(&mut self, blocked: bool) -> Option<Cursor> {
        let r = self.0.get()?;
        let (x, y) = cursor()?;
        let own = owner::at_mouse();
        let part = |v: i32, from: i32, to: i32| f64::from(v - from) / f64::from((to - from).max(1));
        let (x, y) = (part(x, r.left, r.right), part(y, r.top, r.bottom));
        let inside = (0.0..=1.0).contains(&x) && (0.0..=1.0).contains(&y);
        Some(Cursor {
            x: x.clamp(0.0, 1.0),
            y: y.clamp(0.0, 1.0),
            shape: match (inside, blocked && !own) {
                (false, _) => CursorShape::None,
                (true, true) => CursorShape::Forbidden,
                (true, false) => shape(),
            },
            own,
        })
    }
}

impl Injector {
    pub fn new(target: Target) -> Self {
        Self {
            area: Area {
                target,
                known: None,
            },
            blocked: false,
            buttons: BTreeSet::new(),
            keys: BTreeSet::new(),
            win: WinKey::default(),
        }
    }

    /// Until control is over; then everything pressed is released.
    pub(super) fn work(mut self, shared: &Shared) {
        hurry();
        while let Some((came, work)) = shared.next() {
            let begun = Instant::now();
            match work {
                Work::Move(x, y) => {
                    self.move_to(x, y);
                    shared.blocked.store(self.blocked, Ordering::Relaxed);
                }
                Work::Button(b, down) => {
                    let known = down && self.buttons.insert(b) || !down && self.buttons.remove(&b);
                    if known {
                        self.button(b, down, shared);
                    }
                }
                Work::Wheel(notches) => self.wheel(notches, shared),
                // Repeated presses while holding pass through.
                Work::Key(k, down) => {
                    let known = if down {
                        self.keys.insert(k);
                        true
                    } else {
                        self.keys.remove(&k)
                    };
                    if known {
                        self.key(k, down, shared);
                    }
                }
                Work::Release => self.release(),
            }
            shared
                .slowest
                .fetch_max(begun.elapsed().as_micros() as u32, Ordering::Relaxed);
            shared.done(came);
        }
        self.release();
    }

    fn release(&mut self) {
        for b in std::mem::take(&mut self.buttons) {
            send_button(b, false);
        }
        for k in std::mem::take(&mut self.keys) {
            send_key(k, false);
        }
        self.win = WinKey::default();
    }

    /// Cursor to a point (fractions 0…1 of the target).
    fn move_to(&mut self, x: f64, y: f64) {
        if owner::at_mouse() {
            return;
        }
        let Some(r) = self.area.get() else { return };
        let px = r.left + ((r.right - r.left) as f64 * x.clamp(0.0, 1.0)) as i32;
        let py = r.top + ((r.bottom - r.top) as f64 * y.clamp(0.0, 1.0)) as i32;
        self.blocked = own_window_at(px, py);
        if self.blocked {
            return;
        }
        move_mouse(px, py);
    }

    fn over_own(&self) -> bool {
        self.blocked || cursor().is_some_and(|(x, y)| own_window_at(x, y))
    }

    /// Foreign input is not accepted while the person at the computer uses the mouse.
    fn button(&mut self, button: Button, down: bool, shared: &Shared) {
        // A release always passes, otherwise the button gets stuck.
        if down && (owner::at_mouse() || self.over_own() || !under_cursor_open(shared)) {
            return;
        }
        send_button(button, down);
    }

    /// Wheel: `notches` clicks, up is positive.
    fn wheel(&mut self, notches: i32, shared: &Shared) {
        if owner::at_mouse() || self.over_own() || !under_cursor_open(shared) {
            return;
        }
        send(&[mouse(MOUSEEVENTF_WHEEL, notches.clamp(-20, 20) * 120)]);
    }

    /// A key by its scan code (high byte `0xE0` marks an extended one).
    fn key(&mut self, scan: u16, down: bool, shared: &Shared) {
        let all = lock(&shared.gate).open == Open::All;
        let pass = self.win.key(scan, down, all);
        // A release always passes, like that of a button.
        if (down || pass == Pass::Tap) && (owner::at_mouse() || own_window_active()) {
            return;
        }
        match pass {
            Pass::Wait => {}
            Pass::Refuse => {
                lock(&shared.gate).pass(ClosedWindow {
                    kind: SystemWindow::WinKey,
                    handle: 0,
                    process: 0,
                });
            }
            Pass::Tap => {
                send_key(scan, true);
                send_key(scan, false);
            }
            Pass::Send => {
                // SAFETY: only asks the system about the active window.
                if !down || open(unsafe { GetForegroundWindow() }, shared) {
                    send_key(scan, down);
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::input;
    use std::sync::Arc;
    use std::sync::atomic::AtomicBool;

    /// Moves the real cursor: only by hand or in a job of its own.
    #[test]
    #[ignore = "moves the mouse of this computer"]
    fn input_reaches_the_system_and_is_not_taken_for_the_owner() {
        let stop = Arc::new(AtomicBool::new(false));
        // A busy computer: twice as many threads as it has, all of usual priority.
        let load: Vec<_> = (0..std::thread::available_parallelism().map_or(4, |n| n.get()) * 2)
            .map(|_| {
                let stop = stop.clone();
                std::thread::spawn(move || {
                    let mut n = 0u64;
                    while !stop.load(Ordering::Relaxed) {
                        n = std::hint::black_box(n.wrapping_mul(31) + 1);
                    }
                })
            })
            .collect();
        let size = input::begin("0", false).expect("a screen");
        std::thread::sleep(Duration::from_millis(500));
        let (mut own, mut late, mut worst) = (0, 0, Duration::ZERO);
        for i in 0..300 {
            let x = 0.2 + 0.6 * f64::from(i) / 300.0;
            input::move_to(x, 0.5);
            let asked = Instant::now();
            let want = (f64::from(size.0) * x) as i32;
            loop {
                if cursor().is_some_and(|(cx, _)| (cx - want).abs() <= 2) {
                    break;
                }
                if asked.elapsed() > Duration::from_millis(500) {
                    late += 1;
                    break;
                }
                std::thread::sleep(Duration::from_millis(1));
            }
            worst = worst.max(asked.elapsed());
            if input::cursor().is_some_and(|c| c.own) {
                own += 1;
            }
            std::thread::sleep(Duration::from_millis(8));
        }
        println!(
            "== {} ; worst {worst:?}, late {late}, own {own}",
            input::journal()
        );
        // Something that is not ours.
        std::thread::sleep(Duration::from_millis(100));
        let mut alien = [mouse(MOUSEEVENTF_MOVE, 0); 5];
        for a in &mut alien {
            a.Anonymous.mi.dx = 20;
            a.Anonymous.mi.dwExtraInfo = 0;
        }
        // SAFETY: an INPUT array with the right structure size.
        unsafe { SendInput(&alien, size_of::<INPUT>() as i32) };
        std::thread::sleep(Duration::from_millis(100));
        let taken = owner::at_mouse();
        input::end();
        stop.store(true, Ordering::Relaxed);
        for t in load {
            let _ = t.join();
        }
        println!("== an alien movement is seen: {taken}");
        // A virtual computer may stand still for a moment as a whole.
        assert!(late <= 3, "{late} movements were late");
        assert_eq!((own, taken), (0, true));
    }
}
