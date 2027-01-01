//! Windows of the system through which anything can be done with the computer: the command line,
//! the registry, the task manager. The controller's input does not reach them until the person at
//! the computer opens them: one window or all, at the longest until the end of control. Key
//! combinations with Win are closed in the same way, the key alone still opens the Start menu.
//!
//! This is a guard against what is done in passing, not a wall: a program started from a folder
//! still starts, only its window, if it is one of these, takes no input.

/// What a closed window is.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SystemWindow {
    CommandLine,
    PowerShell,
    Terminal,
    Registry,
    TaskManager,
    /// Services, disks, devices, the start of the system.
    Management,
    /// "Run" of the Start menu.
    Run,
    /// Not a window: a combination with the Win key.
    WinKey,
}

/// A window that has not taken the controller's input.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ClosedWindow {
    pub kind: SystemWindow,
    /// Handle and process: a handle may go to another window later. Zeros for [`SystemWindow::WinKey`].
    pub handle: i64,
    pub process: u32,
}

/// What the person at the computer has opened.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub enum Open {
    #[default]
    Nothing,
    One(ClosedWindow),
    All,
}

impl Open {
    fn takes(self, window: ClosedWindow) -> bool {
        match self {
            Self::Nothing => false,
            Self::One(one) => one == window && window.handle != 0,
            Self::All => true,
        }
    }
}

/// What is open and what was refused last.
#[derive(Debug, Default)]
pub struct Gate {
    pub open: Open,
    refused: Option<ClosedWindow>,
}

impl Gate {
    /// Whether the input may go there; if not, it is remembered for [`Self::take`].
    #[cfg_attr(not(windows), allow(dead_code))]
    pub fn pass(&mut self, window: ClosedWindow) -> bool {
        let open = self.open.takes(window);
        if !open {
            self.refused = Some(window);
        }
        open
    }

    /// What was refused since the last question.
    pub fn take(&mut self) -> Option<ClosedWindow> {
        self.refused.take()
    }
}

/// By the program (its file) and the class of the window; `combo`: there is a list with a field in
/// it, as in "Run".
#[cfg_attr(not(windows), allow(dead_code))]
pub fn kind(program: &str, class: &str, combo: bool) -> Option<SystemWindow> {
    use SystemWindow as W;
    Some(match program.to_lowercase().as_str() {
        "powershell.exe" | "pwsh.exe" | "powershell_ise.exe" => W::PowerShell,
        "windowsterminal.exe" | "wt.exe" | "openconsole.exe" => W::Terminal,
        "cmd.exe" | "conhost.exe" => W::CommandLine,
        "regedit.exe" | "regedt32.exe" => W::Registry,
        "taskmgr.exe" => W::TaskManager,
        "mmc.exe" | "msconfig.exe" => W::Management,
        "explorer.exe" if class == "#32770" && combo => W::Run,
        // The system may not tell whose window it is, and any program may have a console.
        _ => match class {
            "ConsoleWindowClass" | "PseudoConsoleWindow" => W::CommandLine,
            "CASCADIA_HOSTING_WINDOW_CLASS" => W::Terminal,
            "RegEdit_RegEdit" => W::Registry,
            "TaskManagerWindow" => W::TaskManager,
            "MMCMainFrame" => W::Management,
            _ => return None,
        },
    })
}

/// What to do with a key.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[cfg_attr(not(windows), allow(dead_code))]
pub enum Pass {
    Send,
    /// Nothing for now.
    Wait,
    /// The Win key was pressed alone: press and release it.
    Tap,
    /// A combination with Win.
    Refuse,
}

/// The Win key waits until it is known whether something is pressed together with it.
#[derive(Debug, Default)]
#[cfg_attr(not(windows), allow(dead_code))]
pub struct WinKey {
    held: bool,
    used: bool,
}

#[cfg_attr(not(windows), allow(dead_code))]
impl WinKey {
    pub fn is(scan: u16) -> bool {
        matches!(scan, 0xE05B | 0xE05C)
    }

    pub fn key(&mut self, scan: u16, down: bool, open: bool) -> Pass {
        match (Self::is(scan), down) {
            (true, true) if open && !self.held => Pass::Send,
            (true, true) => {
                self.held = true;
                Pass::Wait
            }
            (true, false) if self.held => {
                let alone = !self.used;
                *self = Self::default();
                if alone { Pass::Tap } else { Pass::Wait }
            }
            (false, true) if self.held => {
                self.used = true;
                Pass::Refuse
            }
            _ => Pass::Send,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const WIN: u16 = 0xE05B;
    const R: u16 = 0x13;

    fn window(kind: SystemWindow, handle: i64) -> ClosedWindow {
        ClosedWindow {
            kind,
            handle,
            process: 7,
        }
    }

    #[test]
    fn windows_of_the_system_are_known() {
        let of = |program, class| kind(program, class, false);
        assert_eq!(
            of("PowerShell.exe", "ConsoleWindowClass"),
            Some(SystemWindow::PowerShell)
        );
        assert_eq!(
            of("python.exe", "ConsoleWindowClass"),
            Some(SystemWindow::CommandLine)
        );
        assert_eq!(of("", "TaskManagerWindow"), Some(SystemWindow::TaskManager));
        assert_eq!(of("explorer.exe", "CabinetWClass"), None);
        assert_eq!(of("explorer.exe", "#32770"), None);
        assert_eq!(
            kind("explorer.exe", "#32770", true),
            Some(SystemWindow::Run)
        );
        assert_eq!(kind("notepad.exe", "#32770", true), None);
    }

    #[test]
    fn one_window_is_opened_and_not_another() {
        let mut gate = Gate::default();
        let shell = window(SystemWindow::PowerShell, 1);
        assert!(!gate.pass(shell));
        assert_eq!(gate.take(), Some(shell));
        assert_eq!(gate.take(), None);
        gate.open = Open::One(shell);
        assert!(gate.pass(shell));
        assert!(!gate.pass(window(SystemWindow::PowerShell, 2)));
        // The handle has gone to another program.
        assert!(!gate.pass(ClosedWindow {
            process: 8,
            ..shell
        }));
        // A combination of keys is not one window.
        let win = window(SystemWindow::WinKey, 0);
        gate.open = Open::One(win);
        assert!(!gate.pass(win));
        gate.open = Open::All;
        assert!(gate.pass(win));
    }

    #[test]
    fn the_win_key_passes_alone_only() {
        let mut win = WinKey::default();
        assert_eq!(win.key(WIN, true, false), Pass::Wait);
        assert_eq!(win.key(WIN, true, false), Pass::Wait);
        assert_eq!(win.key(WIN, false, false), Pass::Tap);

        assert_eq!(win.key(WIN, true, false), Pass::Wait);
        assert_eq!(win.key(R, true, false), Pass::Refuse);
        assert_eq!(win.key(R, false, false), Pass::Send);
        assert_eq!(win.key(WIN, false, false), Pass::Wait);
        assert_eq!(win.key(R, true, false), Pass::Send);

        assert_eq!(win.key(WIN, true, true), Pass::Send);
        assert_eq!(win.key(R, true, true), Pass::Send);
        assert_eq!(win.key(WIN, false, true), Pass::Send);
    }
}
