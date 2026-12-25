#include "webrtc_audio.h"

#include <windows.h>

#include <mmdeviceapi.h>
#include <objbase.h>

#include <cstring>

namespace {

// CLSID_CWMAudioAEC from wmcodecdsp.h.
constexpr CLSID kVoiceCapture = {
    0x745057c7, 0xf353, 0x4f2d, {0xa7, 0xee, 0x58, 0x43, 0x44, 0x77, 0x73, 0x0e}};

// The list of sound devices as WebRTC sees it: the default device is opened by its name and not by
// its role, everything else is the list of the system.
class DeviceList : public IMMDeviceEnumerator {
 public:
  explicit DeviceList(IMMDeviceEnumerator *system) : system_(system) {}

  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID iid, void **object) override {
    if (iid == __uuidof(IUnknown) || iid == __uuidof(IMMDeviceEnumerator)) {
      AddRef();
      *object = static_cast<IMMDeviceEnumerator *>(this);
      return S_OK;
    }
    return system_->QueryInterface(iid, object);
  }

  ULONG STDMETHODCALLTYPE AddRef() override { return ::InterlockedIncrement(&references_); }

  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG left = ::InterlockedDecrement(&references_);
    if (left == 0) {
      delete this;
    }
    return left;
  }

  HRESULT STDMETHODCALLTYPE EnumAudioEndpoints(EDataFlow flow, DWORD states,
                                               IMMDeviceCollection **devices) override {
    return system_->EnumAudioEndpoints(flow, states, devices);
  }

  HRESULT STDMETHODCALLTYPE GetDefaultAudioEndpoint(EDataFlow flow, ERole role,
                                                    IMMDevice **device) override {
    IMMDevice *found = nullptr;
    const HRESULT result = system_->GetDefaultAudioEndpoint(flow, role, &found);
    if (FAILED(result) || role != eCommunications) {
      *device = found;
      return result;
    }
    LPWSTR id = nullptr;
    if (SUCCEEDED(found->GetId(&id))) {
      const HRESULT named = system_->GetDevice(id, device);
      ::CoTaskMemFree(id);
      if (SUCCEEDED(named)) {
        found->Release();
        return named;
      }
    }
    *device = found;
    return result;
  }

  HRESULT STDMETHODCALLTYPE GetDevice(LPCWSTR id, IMMDevice **device) override {
    return system_->GetDevice(id, device);
  }

  HRESULT STDMETHODCALLTYPE
  RegisterEndpointNotificationCallback(IMMNotificationClient *client) override {
    return system_->RegisterEndpointNotificationCallback(client);
  }

  HRESULT STDMETHODCALLTYPE
  UnregisterEndpointNotificationCallback(IMMNotificationClient *client) override {
    return system_->UnregisterEndpointNotificationCallback(client);
  }

 private:
  ~DeviceList() { system_->Release(); }

  IMMDeviceEnumerator *system_;
  LONG references_ = 1;
};

HRESULT STDAPICALLTYPE CreateInstanceForWebRtc(REFCLSID clsid, LPUNKNOWN outer, DWORD context,
                                               REFIID iid, LPVOID *result) {
  if (IsEqualCLSID(clsid, kVoiceCapture)) {
    if (result) {
      *result = nullptr;
    }
    return REGDB_E_CLASSNOTREG;
  }
  const HRESULT created = ::CoCreateInstance(clsid, outer, context, iid, result);
  if (SUCCEEDED(created) && IsEqualCLSID(clsid, __uuidof(MMDeviceEnumerator)) &&
      IsEqualIID(iid, __uuidof(IMMDeviceEnumerator))) {
    *result = static_cast<IMMDeviceEnumerator *>(
        new DeviceList(static_cast<IMMDeviceEnumerator *>(*result)));
  }
  return created;
}

}  // namespace

bool TuneWebRtcSound() {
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
