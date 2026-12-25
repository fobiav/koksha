#include "flutter_window.h"

#include <optional>
#include <cwchar>
#include <variant>

#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  close_channel_ = std::make_unique<flutter::MethodChannel<>>(
      flutter_controller_->engine()->messenger(), "koksha/close",
      &flutter::StandardMethodCodec::GetInstance());
  close_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<>& call,
             std::unique_ptr<flutter::MethodResult<>> result) {
        const bool* ask = std::get_if<bool>(call.arguments());
        if (call.method_name() != "ask" || !ask) {
          result->NotImplemented();
          return;
        }
        ask_before_close_ = *ask;
        result->Success();
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // With --hidden (autostart) the window is not shown: the app stays in the tray until it is
  // opened.
  const bool hidden = std::wcsstr(::GetCommandLineW(), L"--hidden") != nullptr;
  flutter_controller_->engine()->SetNextFrameCallback([this, hidden]() {
    if (!hidden) this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  close_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_CLOSE && ask_before_close_ && close_channel_) {
    close_channel_->InvokeMethod("requested", nullptr);
    return 0;
  }

  // Alt alone, also at the end of Alt+Shift: the system would wait for a letter of a menu that this
  // window does not have, swallow the next key and beep. Alt+Space comes with a character. The other
  // windows: rust/src/protect.rs.
  if (message == WM_SYSCOMMAND && (wparam & 0xFFF0) == SC_KEYMENU &&
      lparam == 0) {
    return 0;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
