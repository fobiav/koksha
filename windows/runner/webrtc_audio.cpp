#include "webrtc_audio.h"

#include <windows.h>

#include <objbase.h>

#include <cstring>

namespace {

// CLSID_CWMAudioAEC from wmcodecdsp.h.
constexpr CLSID kVoiceCapture = {
    0x745057c7, 0xf353, 0x4f2d, {0xa7, 0xee, 0x58, 0x43, 0x44, 0x77, 0x73, 0x0e}};

HRESULT STDAPICALLTYPE CreateInstanceForWebRtc(REFCLSID clsid, LPUNKNOWN outer, DWORD context,
                                               REFIID iid, LPVOID *result) {
  if (IsEqualCLSID(clsid, kVoiceCapture)) {
    if (result) {
      *result = nullptr;
    }
    return REGDB_E_CLASSNOTREG;
  }
  return ::CoCreateInstance(clsid, outer, context, iid, result);
}

}  // namespace

bool UseFullQualityMicrophone() {
  HMODULE module = ::GetModuleHandleW(L"libwebrtc.dll");
  if (!module) {
    return false;
  }
  auto *base = reinterpret_cast<BYTE *>(module);
  auto *dos = reinterpret_cast<IMAGE_DOS_HEADER *>(base);
  auto *headers = reinterpret_cast<IMAGE_NT_HEADERS *>(base + dos->e_lfanew);
  const auto &imports = headers->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
  if (!imports.VirtualAddress) {
    return false;
  }
  // Only the import of this one library changes, the rest of the program is not affected.
  auto *library = reinterpret_cast<IMAGE_IMPORT_DESCRIPTOR *>(base + imports.VirtualAddress);
  for (; library->Name; ++library) {
    if (!library->OriginalFirstThunk) {
      continue;
    }
    auto *name = reinterpret_cast<IMAGE_THUNK_DATA *>(base + library->OriginalFirstThunk);
    auto *address = reinterpret_cast<IMAGE_THUNK_DATA *>(base + library->FirstThunk);
    for (; name->u1.AddressOfData; ++name, ++address) {
      if (IMAGE_SNAP_BY_ORDINAL(name->u1.Ordinal)) {
        continue;
      }
      auto *import = reinterpret_cast<IMAGE_IMPORT_BY_NAME *>(base + name->u1.AddressOfData);
      if (std::strcmp(reinterpret_cast<const char *>(import->Name), "CoCreateInstance") != 0) {
        continue;
      }
      DWORD access = 0;
      if (!::VirtualProtect(&address->u1.Function, sizeof(address->u1.Function), PAGE_READWRITE,
                            &access)) {
        return false;
      }
      address->u1.Function = reinterpret_cast<ULONG_PTR>(&CreateInstanceForWebRtc);
      ::VirtualProtect(&address->u1.Function, sizeof(address->u1.Function), access, &access);
      return true;
    }
  }
  return false;
}
