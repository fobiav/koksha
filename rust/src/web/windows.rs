use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, Receiver, RecvTimeoutError, Sender};
use std::time::Duration;

use webview2_com::Microsoft::Web::WebView2::Win32::{
    COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL, CreateCoreWebView2EnvironmentWithOptions,
    GetAvailableCoreWebView2BrowserVersionString, ICoreWebView2, ICoreWebView2_2,
    ICoreWebView2Controller, ICoreWebView2Environment, ICoreWebView2Environment2,
};
use webview2_com::{
    CreateCoreWebView2ControllerCompletedHandler, CreateCoreWebView2EnvironmentCompletedHandler,
    NavigationStartingEventHandler, NewWindowRequestedEventHandler,
    WebResourceRequestedEventHandler, take_pwstr,
};
use windows::Win32::Foundation::{E_POINTER, HWND, LPARAM, LRESULT, RECT, WPARAM};
use windows::Win32::Graphics::Gdi::{CreateRectRgn, SetWindowRgn};
use windows::Win32::System::Com::{COINIT_APARTMENTTHREADED, CoInitializeEx, CoTaskMemFree};
use windows::Win32::UI::Shell::{SHCreateMemStream, ShellExecuteW};
use windows::Win32::UI::WindowsAndMessaging::{
    CreateWindowExW, DefWindowProcW, DestroyWindow, DispatchMessageW, GetForegroundWindow,
    GetWindowThreadProcessId, HWND_TOP, IsWindow, MSG, PM_REMOVE, PeekMessageW, RegisterClassW,
    SW_HIDE, SW_SHOWNA, SW_SHOWNORMAL, SWP_NOACTIVATE, SetWindowPos, ShowWindow, TranslateMessage,
    WNDCLASSW, WS_CHILD, WS_CLIPCHILDREN, WS_CLIPSIBLINGS,
};
use windows::core::{HSTRING, Interface, PCWSTR, PWSTR, w};

use super::{Place, external, wrapper_html, wrapper_url};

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

/// An open page. The window and page live in their own thread; dropping it closes them.
pub struct Page {
    commands: Sender<Place>,
    failed: Arc<AtomicBool>,
}

impl Page {
    /// Open `url` over the app window that is focused now. `referer`: on whose behalf (without it
    /// YouTube does not show the clip).
    pub fn open(url: String, referer: String, data_dir: String) -> Option<Page> {
        let parent = foreground()?;
        let (commands, rx) = mpsc::channel();
        let failed = Arc::new(AtomicBool::new(false));
        let flag = failed.clone();
        // HWND cannot be passed between threads as a type, but the number itself can.
        let parent = parent.0 as isize;
        std::thread::Builder::new()
            .name("web-page".into())
            .spawn(move || {
                let parent = HWND(parent as *mut _);
                if run(parent, &url, &referer, &data_dir, &rx).is_err() {
                    flag.store(true, Ordering::Relaxed);
                }
            })
            .ok()?;
        Some(Page { commands, failed })
    }

    pub fn place(&self, place: Place) {
        let _ = self.commands.send(place);
    }

    /// The page did not open: show it in the browser.
    pub fn failed(&self) -> bool {
        self.failed.load(Ordering::Relaxed)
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
    url: &str,
    referer: &str,
    data_dir: &str,
    commands: &Receiver<Place>,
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
        let result = show(host, url, referer, data_dir, commands);
        let _ = DestroyWindow(host);
        result
    }
}

unsafe fn show(
    host: HWND,
    url: &str,
    referer: &str,
    data_dir: &str,
    commands: &Receiver<Place>,
) -> Result<(), Error> {
    let environment = environment(data_dir)?;
    let controller = controller(&environment, host)?;
    // SAFETY: see `run`.
    unsafe {
        let page = controller.CoreWebView2()?;
        let home = match wrapper_url(referer) {
            Some(home) => {
                serve(&environment, &page, &home, wrapper_html(url))?;
                page.Navigate(&HSTRING::from(home.as_str()))?;
                home
            }
            None => {
                let request = environment
                    .cast::<ICoreWebView2Environment2>()?
                    .CreateWebResourceRequest(
                        &HSTRING::from(url),
                        w!("GET"),
                        None,
                        &HSTRING::from(format!("Referer: {referer}")),
                    )?;
                page.cast::<ICoreWebView2_2>()?
                    .NavigateWithWebResourceRequest(&request)?;
                url.to_owned()
            }
        };
        keep_inside(&page, home)?;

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
            let mut next = match commands.recv_timeout(Duration::from_millis(8)) {
                Ok(p) => p,
                Err(RecvTimeoutError::Timeout) => continue,
                Err(RecvTimeoutError::Disconnected) => {
                    let _ = controller.Close();
                    return Ok(());
                }
            };
            while let Ok(p) = commands.try_recv() {
                next = p;
            }
            if next != shown {
                apply(host, &controller, shown, next)?;
                shown = next;
            }
        }
    }
}

/// The page at `home` is given from memory and is never asked of the server.
unsafe fn serve(
    environment: &ICoreWebView2Environment,
    page: &ICoreWebView2,
    home: &str,
    html: String,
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
        if (old.width, old.height) != (p.width, p.height) {
            controller.SetBounds(RECT {
                left: 0,
                top: 0,
                right: p.width,
                bottom: p.height,
            })?;
        }
        if old.visible != p.visible {
            controller.SetIsVisible(p.visible)?;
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
        let _ = ShowWindow(host, if p.visible { SW_SHOWNA } else { SW_HIDE });
        let _ = controller.NotifyParentWindowPositionChanged();
    }
    Ok(())
}

fn environment(data_dir: &str) -> Result<ICoreWebView2Environment, Error> {
    let dir = HSTRING::from(data_dir);
    let (tx, rx) = mpsc::channel();
    CreateCoreWebView2EnvironmentCompletedHandler::wait_for_async_operation(
        Box::new(move |handler| {
            // SAFETY: the strings live until the end of the call.
            unsafe {
                CreateCoreWebView2EnvironmentWithOptions(PCWSTR::null(), &dir, None, &handler)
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
