use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::sync::{Arc, Mutex, PoisonError};
use std::time::Duration;

use webview2_com::Microsoft::Web::WebView2::Win32::{
    COREWEBVIEW2_KEY_EVENT_KIND, COREWEBVIEW2_KEY_EVENT_KIND_KEY_DOWN,
    COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL, CreateCoreWebView2EnvironmentWithOptions,
    GetAvailableCoreWebView2BrowserVersionString, ICoreWebView2, ICoreWebView2Controller,
    ICoreWebView2Environment, ICoreWebView2EnvironmentOptions,
};
use webview2_com::{
    AcceleratorKeyPressedEventHandler, AddScriptToExecuteOnDocumentCreatedCompletedHandler,
    CoreWebView2EnvironmentOptions, CreateCoreWebView2ControllerCompletedHandler,
    CreateCoreWebView2EnvironmentCompletedHandler, ExecuteScriptCompletedHandler,
    NavigationCompletedEventHandler, NavigationStartingEventHandler,
    NewWindowRequestedEventHandler, WebMessageReceivedEventHandler,
    WebResourceRequestedEventHandler, take_pwstr,
};
use windows::Win32::Foundation::{E_POINTER, HWND, LPARAM, LRESULT, RECT, WPARAM};
use windows::Win32::Graphics::Gdi::{CreateRectRgn, SetWindowRgn};
use windows::Win32::System::Com::{COINIT_APARTMENTTHREADED, CoInitializeEx, CoTaskMemFree};
use windows::Win32::UI::Input::KeyboardAndMouse::VK_ESCAPE;
use windows::Win32::UI::Shell::{SHCreateMemStream, ShellExecuteW};
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, GetForegroundWindow,
    GetWindowThreadProcessId, HWND_TOP, IsWindow, MSG, PM_REMOVE, PeekMessageW, RegisterClassW,
    SW_HIDE, SW_SHOWNA, SW_SHOWNORMAL, SWP_NOACTIVATE, SetParent, SetWindowPos, ShowWindow,
    TranslateMessage, WNDCLASSW, WS_CHILD, WS_CLIPCHILDREN, WS_CLIPSIBLINGS,
};
use windows::core::{HSTRING, PCWSTR, PWSTR, w};

use super::{ClipAsk, ClipEvent, ClipEventKind, PLAYER, Place, WHEEL, external, wrapper_url};

type Error = webview2_com::Error;

/// Whether the system has WebView2 (Windows 11 always, 10 almost always).
pub fn supported() -> bool {
    let mut version = PWSTR::null();
    // SAFETY: the version string is allocated by the system and freed by us.
    unsafe {
        let ok = GetAvailableCoreWebView2BrowserVersionString(PCWSTR::null(), &mut version).is_ok()
            && !version.is_null();
        CoTaskMemFree(Some(version.0.cast()));
        ok
    }
}

enum Command {
    /// The window to lie in.
    Come(isize),
    Place(Place),
    Run(String),
}

type Listener = Arc<Mutex<Option<Box<dyn Fn(ClipEvent) + Send>>>>;

fn tell(listener: &Listener, event: ClipEvent) {
    if let Some(told) = &*listener.lock().unwrap_or_else(PoisonError::into_inner) {
        told(event);
    }
}

/// An open page. The window and page live in their own thread; dropping it closes them.
pub struct Page {
    commands: Sender<Command>,
    listener: Listener,
}

impl Page {
    /// An empty player in the app window that is focused now, not seen yet. `referer`: on whose
    /// behalf (without it YouTube does not show clips).
    pub fn open(referer: &str, data_dir: String) -> Option<Page> {
        let home = wrapper_url(referer)?;
        // HWND cannot be passed between threads as a type, but the number itself can.
        let parent = foreground()?.0 as isize;
        let (commands, rx) = mpsc::channel();
        let listener = Listener::default();
        let told = listener.clone();
        std::thread::Builder::new()
            .name("web-page".into())
            .spawn(move || {
                let parent = HWND(parent as *mut _);
                let result = run(parent, &home, &data_dir, &rx, &told);
                let kind = match result {
                    Ok(()) => ClipEventKind::Gone,
                    Err(e) => {
                        crate::journal::add("YouTube", format!("the page did not open: {e:?}"));
                        ClipEventKind::Refused
                    }
                };
                tell(&told, ClipEvent::only(kind));
            })
            .ok()?;
        Some(Page { commands, listener })
    }

    /// Who is told what happens in the player.
    pub fn listen(&self, told: impl Fn(ClipEvent) + Send + 'static) {
        *self.listener.lock().unwrap_or_else(PoisonError::into_inner) = Some(Box::new(told));
    }

    /// Into the app window that is focused now.
    pub fn come(&self) {
        if let Some(window) = foreground() {
            let _ = self.commands.send(Command::Come(window.0 as isize));
        }
    }

    pub fn place(&self, place: Place) {
        let _ = self.commands.send(Command::Place(place));
    }

    pub fn ask(&self, ask: &ClipAsk) {
        if let Some(script) = ask.script() {
            let _ = self.commands.send(Command::Run(script));
        }
    }
}

/// The window of our app being used now.
fn foreground() -> Option<HWND> {
    // SAFETY: only asks about a window.
    unsafe {
        let hwnd = GetForegroundWindow();
        let mut pid = 0;
        GetWindowThreadProcessId(hwnd, Some(&mut pid));
        (pid == std::process::id()).then_some(hwnd)
    }
}

unsafe extern "system" fn wnd_proc(hwnd: HWND, msg: u32, wp: WPARAM, lp: LPARAM) -> LRESULT {
    // SAFETY: standard handling of our own window.
    unsafe { DefWindowProcW(hwnd, msg, wp, lp) }
}

fn run(
    parent: HWND,
    home: &str,
    data_dir: &str,
    commands: &Receiver<Command>,
    listener: &Listener,
) -> Result<(), Error> {
    // SAFETY: our own thread with its message queue; the window and COM objects are created, live
    // and are freed only in it.
    unsafe {
        CoInitializeEx(None, COINIT_APARTMENTTHREADED)
            .ok()
            .map_err(Error::WindowsError)?;
        let class = w!("KokshaWebPage");
        RegisterClassW(&WNDCLASSW {
            lpfnWndProc: Some(wnd_proc),
            lpszClassName: class,
            ..Default::default()
        });
        let host = CreateWindowExW(
            Default::default(),
            class,
            w!(""),
            WS_CHILD | WS_CLIPCHILDREN | WS_CLIPSIBLINGS,
            0,
            0,
            1,
            1,
            Some(parent),
            None,
            None,
            None,
        )
        .map_err(Error::WindowsError)?;
        let result = show(host, home, data_dir, commands, listener);
        let _ = DestroyWindow(host);
        result
    }
}

unsafe fn show(
    host: HWND,
    home: &str,
    data_dir: &str,
    commands: &Receiver<Command>,
    listener: &Listener,
) -> Result<(), Error> {
    let environment = environment(data_dir)?;
    let controller = controller(&environment, host)?;
    // SAFETY: see `run`.
    unsafe {
        let page = controller.CoreWebView2()?;
        serve(&environment, &page, home, PLAYER)?;
        keep_inside(&page, home.to_owned())?;
        hear(&controller, &page, listener)?;
        page.AddScriptToExecuteOnDocumentCreated(
            &HSTRING::from(WHEEL),
            &AddScriptToExecuteOnDocumentCreatedCompletedHandler::create(Box::new(|_, _| Ok(()))),
        )?;
        // What is asked of a page that is not there yet would be lost.
        page.Navigate(&HSTRING::from(home))?;
        let mut early: Option<Vec<String>> = Some(Vec::new());
        let (loaded, is_loaded) = mpsc::channel();
        let mut token = 0;
        page.add_NavigationCompleted(
            &NavigationCompletedEventHandler::create(Box::new(move |_, _| {
                let _ = loaded.send(());
                Ok(())
            })),
            &mut token,
        )?;

        let mut shown = Place::default();
        loop {
            let mut msg = MSG::default();
            while PeekMessageW(&mut msg, None, 0, 0, PM_REMOVE).as_bool() {
                let _ = TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }
            // The app window was closed together with ours.
            if !IsWindow(Some(host)).as_bool() {
                return Ok(());
            }
            if is_loaded.try_recv().is_ok() {
                for script in early.take().into_iter().flatten() {
                    execute(&page, &script)?;
                }
            }
            let mut next = None;
            let first = match commands.recv_timeout(Duration::from_millis(8)) {
                Ok(c) => c,
                Err(RecvTimeoutError::Timeout) => continue,
                Err(RecvTimeoutError::Disconnected) => {
                    let _ = controller.Close();
                    return Ok(());
                }
            };
            for command in std::iter::once(first).chain(commands.try_iter()) {
                match command {
                    Command::Place(p) => next = Some(p),
                    Command::Come(window) => {
                        let _ = SetParent(host, Some(HWND(window as *mut _)));
                    }
                    Command::Run(script) => match &mut early {
                        Some(early) => early.push(script),
                        None => execute(&page, &script)?,
                    },
                }
            }
            if let Some(next) = next.filter(|n| *n != shown) {
                apply(host, &controller, shown, next)?;
                shown = next;
            }
        }
    }
}

unsafe fn execute(page: &ICoreWebView2, script: &str) -> Result<(), Error> {
    // SAFETY: the page lives in this thread.
    unsafe {
        page.ExecuteScript(
            &HSTRING::from(script),
            &ExecuteScriptCompletedHandler::create(Box::new(|_, _| Ok(()))),
        )?;
    }
    Ok(())
}

/// What the page says, and Esc pressed in it: the keyboard is there after a press on the picture.
unsafe fn hear(
    controller: &ICoreWebView2Controller,
    page: &ICoreWebView2,
    listener: &Listener,
) -> Result<(), Error> {
    let mut token = 0;
    let said = listener.clone();
    let pressed = listener.clone();
    // SAFETY: the page and its handlers live in this thread.
    unsafe {
        page.add_WebMessageReceived(
            &WebMessageReceivedEventHandler::create(Box::new(move |_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut message = PWSTR::null();
                args.TryGetWebMessageAsString(&mut message)?;
                if let Some(event) = ClipEvent::read(&take_pwstr(message)) {
                    tell(&said, event);
                }
                Ok(())
            })),
            &mut token,
        )?;
        controller.add_AcceleratorKeyPressed(
            &AcceleratorKeyPressedEventHandler::create(Box::new(move |_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut kind = COREWEBVIEW2_KEY_EVENT_KIND::default();
                let mut key = 0;
                args.KeyEventKind(&mut kind)?;
                args.VirtualKey(&mut key)?;
                if kind == COREWEBVIEW2_KEY_EVENT_KIND_KEY_DOWN && key == u32::from(VK_ESCAPE.0) {
                    args.SetHandled(true)?;
                    tell(&pressed, ClipEvent::only(ClipEventKind::Escape));
                }
                Ok(())
            })),
            &mut token,
        )?;
    }
    Ok(())
}

/// The page at `home` is given from memory and is never asked of the server.
unsafe fn serve(
    environment: &ICoreWebView2Environment,
    page: &ICoreWebView2,
    home: &str,
    html: &'static str,
) -> Result<(), Error> {
    let environment = environment.clone();
    let wanted = home.to_owned();
    let mut token = 0;
    // SAFETY: the page and its handlers live in this thread.
    unsafe {
        page.AddWebResourceRequestedFilter(
            &HSTRING::from(home),
            COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL,
        )?;
        page.add_WebResourceRequested(
            &WebResourceRequestedEventHandler::create(Box::new(move |_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut uri = PWSTR::null();
                args.Request()?.Uri(&mut uri)?;
                if take_pwstr(uri) != wanted {
                    return Ok(());
                }
                let body = SHCreateMemStream(Some(html.as_bytes()));
                let response = environment.CreateWebResourceResponse(
                    body.as_ref(),
                    200,
                    w!("OK"),
                    w!("Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store"),
                )?;
                args.SetResponse(&response)
            })),
            &mut token,
        )?;
    }
    Ok(())
}

/// The clip stays in its place; any other page ("Watch on YouTube", the logo, a new window) opens
/// in the browser, not in a window of the app.
unsafe fn keep_inside(page: &ICoreWebView2, home: String) -> Result<(), Error> {
    let mut token = 0;
    // SAFETY: the page and its handlers live in this thread.
    unsafe {
        page.add_NavigationStarting(
            &NavigationStartingEventHandler::create(Box::new(move |_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut uri = PWSTR::null();
                args.Uri(&mut uri)?;
                let uri = take_pwstr(uri);
                if uri != home {
                    args.SetCancel(true)?;
                    browse(&uri);
                }
                Ok(())
            })),
            &mut token,
        )?;
        page.add_NewWindowRequested(
            &NewWindowRequestedEventHandler::create(Box::new(|_, args| {
                let Some(args) = args else { return Ok(()) };
                let mut uri = PWSTR::null();
                args.Uri(&mut uri)?;
                args.SetHandled(true)?;
                browse(&take_pwstr(uri));
                Ok(())
            })),
            &mut token,
        )?;
    }
    Ok(())
}

fn browse(uri: &str) {
    if !external(uri) {
        return;
    }
    // SAFETY: the strings live until the end of the call.
    unsafe {
        ShellExecuteW(
            None,
            w!("open"),
            &HSTRING::from(uri),
            PCWSTR::null(),
            PCWSTR::null(),
            SW_SHOWNORMAL,
        );
    }
}

unsafe fn apply(
    host: HWND,
    controller: &ICoreWebView2Controller,
    old: Place,
    p: Place,
) -> Result<(), Error> {
    // SAFETY: our own window in our own thread; the region belongs to the system after
    // `SetWindowRgn`.
    unsafe {
        // Hidden: it keeps its size, or the player would start with a small picture again.
        if !p.visible {
            controller.SetIsVisible(false)?;
            let _ = ShowWindow(host, SW_HIDE);
            return Ok(());
        }
        if (old.width, old.height) != (p.width, p.height) {
            controller.SetBounds(RECT {
                left: 0,
                top: 0,
                right: p.width,
                bottom: p.height,
            })?;
        }
        if !old.visible {
            controller.SetIsVisible(true)?;
        }
        let _ = SetWindowPos(
            host,
            Some(HWND_TOP),
            p.left,
            p.top,
            p.width,
            p.height,
            SWP_NOACTIVATE,
        );
        SetWindowRgn(
            host,
            Some(CreateRectRgn(0, p.clip_top, p.width, p.clip_bottom)),
            true,
        );
        let _ = ShowWindow(host, SW_SHOWNA);
        let _ = controller.NotifyParentWindowPositionChanged();
    }
    Ok(())
}

fn environment(data_dir: &str) -> Result<ICoreWebView2Environment, Error> {
    let dir = HSTRING::from(data_dir);
    let options = CoreWebView2EnvironmentOptions::default();
    // A clip is started with a button of the app, which the page knows nothing of.
    // SAFETY: nobody else has the options yet.
    unsafe {
        options.set_additional_browser_arguments(
            "--autoplay-policy=no-user-gesture-required".to_owned(),
        );
    }
    let options: ICoreWebView2EnvironmentOptions = options.into();
    let (tx, rx) = mpsc::channel();
    CreateCoreWebView2EnvironmentCompletedHandler::wait_for_async_operation(
        Box::new(move |handler| {
            // SAFETY: the strings live until the end of the call.
            unsafe {
                CreateCoreWebView2EnvironmentWithOptions(PCWSTR::null(), &dir, &options, &handler)
                    .map_err(Error::WindowsError)
            }
        }),
        Box::new(move |code, env| {
            code?;
            let _ = tx.send(env.ok_or_else(|| windows::core::Error::from(E_POINTER)));
            Ok(())
        }),
    )?;
    Ok(rx.recv().map_err(|_| Error::SendError)??)
}

fn controller(
    env: &ICoreWebView2Environment,
    host: HWND,
) -> Result<ICoreWebView2Controller, Error> {
    let env = env.clone();
    let (tx, rx) = mpsc::channel();
    CreateCoreWebView2ControllerCompletedHandler::wait_for_async_operation(
        Box::new(move |handler| {
            // SAFETY: the window outlives the page.
            unsafe {
                env.CreateCoreWebView2Controller(host, &handler)
                    .map_err(Error::WindowsError)
            }
        }),
        Box::new(move |code, c| {
            code?;
            let _ = tx.send(c.ok_or_else(|| windows::core::Error::from(E_POINTER)));
            Ok(())
        }),
    )?;
    Ok(rx.recv().map_err(|_| Error::SendError)??)
}
