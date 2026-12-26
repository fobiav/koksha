#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <cwchar>

#include "app_links/app_links_plugin_c_api.h"
#include "flutter_window.h"
#include "hung_instance.h"
#include "taskbar.h"
#include "utils.h"
#include "webrtc_audio.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // An update: this new version puts itself in place of the old one and starts it.
  if (std::wcsncmp(command_line, L"--apply-update ", 15) == 0) {
    HMODULE core = ::LoadLibraryW(L"koksha_core.dll");
    auto apply = core ? reinterpret_cast<int (*)()>(
                            ::GetProcAddress(core, "koksha_apply_update"))
                      : nullptr;
    return apply ? apply() : EXIT_FAILURE;
  }
  // A helper of the running app, without a window: it captures the screen.
  if (std::wcsncmp(command_line, L"--capture-screen ", 17) == 0) {
    HMODULE core = ::LoadLibraryW(L"koksha_core.dll");
    auto capture = core ? reinterpret_cast<int (*)()>(
                              ::GetProcAddress(core, "koksha_capture_screen"))
                        : nullptr;
    return capture ? capture() : EXIT_FAILURE;
  }
  // Another one: it hides the cursor and gives it back whatever happens to the app.
  if (std::wcscmp(command_line, L"--hide-cursor") == 0) {
    HMODULE core = ::LoadLibraryW(L"koksha_core.dll");
    auto hide = core ? reinterpret_cast<int (*)()>(
                           ::GetProcAddress(core, "koksha_hide_cursor"))
                     : nullptr;
    return hide ? hide() : EXIT_FAILURE;
  }
  EndHungInstance();
  // A koksha:// link goes to the app if it is already running, no second window opens.
  if (SendAppLinkToInstance()) {
    return EXIT_SUCCESS;
  }
  RegisterUrlScheme(L"koksha");

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  UseWindowIconOnTaskbar();
  TuneWebRtcSound();

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"koksha", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
