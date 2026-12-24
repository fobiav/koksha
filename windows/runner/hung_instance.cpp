#include "hung_instance.h"

#include <windows.h>

#include <vector>

namespace {

// A copy that works answers at once, a busy one within this time.
constexpr UINT kAnswerMs = 5000;
constexpr DWORD kEndMs = 5000;

bool IsThisApp(HANDLE process) {
  std::vector<wchar_t> own(32768), other(32768);
  DWORD length = static_cast<DWORD>(other.size());
  return ::GetModuleFileNameW(nullptr, own.data(),
                              static_cast<DWORD>(own.size())) &&
         ::QueryFullProcessImageNameW(process, 0, other.data(), &length) &&
         ::_wcsicmp(own.data(), other.data()) == 0;
}

BOOL CALLBACK Check(HWND window, LPARAM) {
  wchar_t name[64] = {};
  ::GetClassNameW(window, name, 64);
  if (::wcscmp(name, L"FLUTTER_RUNNER_WIN32_WINDOW") != 0) {
    return TRUE;
  }
  DWORD id = 0;
  ::GetWindowThreadProcessId(window, &id);
  if (id == ::GetCurrentProcessId()) {
    return TRUE;
  }
  HANDLE process = ::OpenProcess(
      PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_TERMINATE | SYNCHRONIZE,
      FALSE, id);
  if (!process) {
    return TRUE;
  }
  DWORD_PTR result = 0;
  if (IsThisApp(process) &&
      !::SendMessageTimeoutW(window, WM_NULL, 0, 0, SMTO_NORMAL, kAnswerMs,
                             &result) &&
      ::GetLastError() == ERROR_TIMEOUT) {
    ::TerminateProcess(process, EXIT_FAILURE);
    ::WaitForSingleObject(process, kEndMs);
  }
  ::CloseHandle(process);
  return TRUE;
}

}  // namespace

void EndHungInstance() { ::EnumWindows(Check, 0); }
