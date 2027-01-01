//! Remote control: the controller's input into the shared screen or window (a thin layer over
//! [`crate::input`]), and what is shared.

use flutter_rust_bridge::frb;

use crate::error::CoreError;
use crate::input::{self, Button};
use crate::minimized;

pub use crate::input::{ClosedWindow, CursorShape, SystemWindow};
pub use crate::minimized::MinimizedWindow;

/// Size of the shared source in pixels.
#[frb(non_opaque)]
pub struct InputArea {
    pub width: u32,
    pub height: u32,
}

/// Whether this system can accept someone's input.
#[frb(sync)]
pub fn input_supported() -> bool {
    input::supported()
}

/// Start accepting input for the shared source (`id` from the sharing list).
#[frb(sync)]
pub fn input_begin(source_id: String, window: bool) -> Option<InputArea> {
    input::begin(&source_id, window).map(|(width, height)| InputArea { width, height })
}

/// Size of a screen or window from the sharing list in pixels.
#[frb(sync)]
pub fn source_size(source_id: String, window: bool) -> Option<InputArea> {
    input::source_size(&source_id, window).map(|(width, height)| InputArea { width, height })
}

#[frb(mirror(MinimizedWindow), non_opaque)]
pub struct _MinimizedWindow {
    pub id: String,
    pub title: String,
}

/// Minimized windows of other programs: they are not in the sharing list until opened (Windows).
#[frb(sync)]
pub fn minimized_windows() -> Vec<MinimizedWindow> {
    minimized::list()
}

/// Opens a minimized window; it gets into the sharing list a moment later.
#[frb(sync)]
pub fn open_window(id: String) {
    minimized::open(&id);
}

/// The encoder treats this video track as a screen, not as a camera (Windows); `false` if it could
/// not be told. `hurry`: somebody controls it, so every frame is sent at once. While a shared window is
/// minimized, its last picture is sent.
#[frb(sync)]
pub fn mark_as_screen(track_id: String, hurry: bool) -> bool {
    #[cfg(windows)]
    {
        crate::plugin::keep_last_picture(&track_id);
        crate::plugin::mark_as_screen(&track_id, hurry)
    }
    #[cfg(not(windows))]
    {
        let _ = (track_id, hurry);
        false
    }
}

/// What the controller may use from now on; whatever is pressed is released.
#[frb(sync)]
pub fn input_permit(mouse: bool, keyboard: bool) {
    input::permit(mouse, keyboard);
}

#[frb(mirror(SystemWindow))]
pub enum _SystemWindow {
    CommandLine,
    PowerShell,
    Terminal,
    Registry,
    TaskManager,
    Management,
    Run,
    WinKey,
}

#[frb(mirror(ClosedWindow), non_opaque)]
pub struct _ClosedWindow {
    pub kind: SystemWindow,
    pub handle: i64,
    pub process: u32,
}

/// Windows of the system for the controller: none, this one, or all of them until [`input_end`];
/// whatever is pressed is released.
#[frb(sync)]
pub fn input_open_system(all: bool, one: Option<ClosedWindow>) {
    input::open_system(all, one);
}

/// The closed window of the system that has not taken the controller's input since the last question.
#[frb(sync)]
pub fn input_closed() -> Option<ClosedWindow> {
    input::closed()
}

/// Begins a direct line for the input to the computer I control: past the interface of both, from
/// core to core. The description goes to the other side.
pub async fn control_line_offer(stun: Vec<String>) -> Result<String, CoreError> {
    input::line_offer(stun).await
}

/// The other side, whom I let control this computer: the description for the answer. The line lives
/// until [`input_end`].
pub async fn control_line_answer(offer: String, stun: Vec<String>) -> Result<String, CoreError> {
    input::line_answer(offer, stun).await
}

#[frb(sync)]
pub fn control_line_accept(answer: String) {
    input::line_accept(answer);
}

/// Whether the line is open; it may break at any time.
#[frb(sync)]
pub fn control_line_up() -> bool {
    input::line_up()
}

/// A message of remote control; `false`: there is no line, it has to go another way. A `movement`
/// may be replaced by a newer one or lost.
#[frb(sync)]
pub fn control_line_send(message: String, movement: bool) -> bool {
    input::line_send(message, movement)
}

/// How the input goes over the line.
#[frb(non_opaque)]
pub struct ControlTrip {
    /// One way, ms.
    pub ms: f64,
    /// Movements that do not arrive, %.
    pub lost: f64,
}

#[frb(sync)]
pub fn control_line_trip() -> Option<ControlTrip> {
    input::line_trip().map(|t| ControlTrip {
        ms: t.ms,
        lost: t.lost,
    })
}

#[frb(sync)]
pub fn control_line_close() {
    input::line_close();
}

/// Hides the cursor of the whole system until [`input_end`], except while the person at the
/// computer moves the mouse (Windows).
#[frb(sync)]
pub fn input_hide_cursor(on: bool) {
    input::hide_cursor(on);
}

/// End control and release everything pressed.
#[frb(sync)]
pub fn input_end() {
    input::end();
}

/// Whether the emergency stop (Esc twice) was pressed since the last question.
#[frb(sync)]
pub fn input_stop_pressed() -> bool {
    input::stop_pressed()
}

/// What the controller's input was like since the last question, for the journal; empty: nothing.
#[frb(sync)]
pub fn input_journal() -> String {
    input::journal()
}

/// How long the controller's input waits and is being done here, ms; nothing until some has come.
#[frb(sync)]
pub fn input_delay() -> Option<f64> {
    input::delay()
}

/// The system cursor over the shared source.
#[frb(non_opaque)]
pub struct InputCursor {
    /// Fractions 0…1 of the source.
    pub x: f64,
    pub y: f64,
    pub shape: CursorShape,
    /// The person at the computer is moving it, not the controller.
    pub own: bool,
}

#[frb(mirror(CursorShape))]
pub enum _CursorShape {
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
    Diagonal,
    AntiDiagonal,
    Forbidden,
    Help,
}

/// Where the cursor is now; `None` when nobody controls.
#[frb(sync)]
pub fn input_cursor() -> Option<InputCursor> {
    input::cursor().map(|c| InputCursor {
        x: c.x,
        y: c.y,
        shape: c.shape,
        own: c.own,
    })
}

/// Cursor to a point: fractions 0…1 of the source.
#[frb(sync)]
pub fn input_move(x: f64, y: f64) {
    input::move_to(x, y);
}

/// Mouse button: 0 left, 1 right, 2 middle.
#[frb(sync)]
pub fn input_button(button: u8, down: bool) {
    if let Some(button) = Button::from_number(button) {
        input::button(button, down);
    }
}

/// Wheel: clicks, up is positive.
#[frb(sync)]
pub fn input_wheel(notches: i32) {
    input::wheel(notches);
}

/// A key by its USB HID code.
#[frb(sync)]
pub fn input_key(hid: u32, down: bool) {
    input::key(hid, down);
}

/// Which keys (USB HID codes) are held now, in any program: hotkeys above other programs.
#[frb(sync)]
pub fn keys_down(hids: Vec<u32>) -> Vec<bool> {
    input::keys_down(&hids)
}
