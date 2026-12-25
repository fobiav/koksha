#include "taskbar.h"

#include <windows.h>

#include <propkey.h>
#include <propsys.h>
#include <propvarutil.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <cwchar>
#include <string>
#include <vector>

namespace {

using Microsoft::WRL::ComPtr;

// Not the name for notifications ("Koksha.Client"), which has a picture of its
// own in the registry.
constexpr wchar_t kId[] = L"Koksha.App";

// Whether the shortcut starts this app without the id: a window with the id
// would stand apart from such a button.
bool LeadsHereWithoutId(const std::wstring& path, const wchar_t* own) {
  ComPtr<IShellLinkW> link;
  ComPtr<IPersistFile> file;
  if (FAILED(::CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&link))) ||
      FAILED(link.As(&file)) || FAILED(file->Load(path.c_str(), STGM_READ))) {
    return false;
  }
  wchar_t target[MAX_PATH] = {};
  if (link->GetPath(target, MAX_PATH, nullptr, 0) != S_OK ||
      ::_wcsicmp(target, own) != 0) {
    return false;
  }
  ComPtr<IPropertyStore> store;
  PROPVARIANT value;
  ::PropVariantInit(&value);
  bool same = SUCCEEDED(link.As(&store)) &&
              SUCCEEDED(store->GetValue(PKEY_AppUserModel_ID, &value)) &&
              value.vt == VT_LPWSTR && ::wcscmp(value.pwszVal, kId) == 0;
  ::PropVariantClear(&value);
  return !same;
}

bool PinnedWithoutId() {
  PWSTR data = nullptr;
  std::wstring folder;
  if (SUCCEEDED(::SHGetKnownFolderPath(FOLDERID_UserPinned, 0, nullptr, &data))) {
    folder = std::wstring(data) + L"\\TaskBar\\";
  }
  ::CoTaskMemFree(data);
  std::vector<wchar_t> own(32768);
  if (folder.empty() ||
      !::GetModuleFileNameW(nullptr, own.data(), static_cast<DWORD>(own.size()))) {
    return false;
  }
  WIN32_FIND_DATAW found;
  HANDLE search = ::FindFirstFileW((folder + L"*.lnk").c_str(), &found);
  if (search == INVALID_HANDLE_VALUE) {
    return false;
  }
  bool pinned = false;
  do {
    pinned = LeadsHereWithoutId(folder + found.cFileName, own.data());
  } while (!pinned && ::FindNextFileW(search, &found));
  ::FindClose(search);
  return pinned;
}

}  // namespace

void UseWindowIconOnTaskbar() {
  if (!PinnedWithoutId()) {
    ::SetCurrentProcessExplicitAppUserModelID(kId);
  }
}
