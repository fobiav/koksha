#include <windows.h>
#include <mmdeviceapi.h>
#include <audiopolicy.h>
#include <audioclient.h>
#include <cstdio>
#include <string>
#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "user32.lib")
template <class T> struct P { T* p = nullptr; T* operator->() { return p; } T** operator&() { return &p; } };
#include "../windows/runner/webrtc_audio.cpp"
static volatile long ducks = 0, unducks = 0;
struct N : IAudioVolumeDuckNotification {
  ULONG __stdcall AddRef() { return 2; } ULONG __stdcall Release() { return 1; }
  HRESULT __stdcall QueryInterface(REFIID, void** o) { *o = this; return S_OK; }
  HRESULT __stdcall OnVolumeDuckNotification(LPCWSTR, UINT32) { InterlockedIncrement(&ducks); return S_OK; }
  HRESULT __stdcall OnVolumeUnduckNotification(LPCWSTR) { InterlockedIncrement(&unducks); return S_OK; }
};
static void check(const char* what, HRESULT hr) { if (FAILED(hr)) { printf("  %s failed %lx\n", what, hr); fflush(stdout); ExitProcess(1); } }
static IAudioClient* open(IMMDevice* d, int category) {
  IAudioClient2* c = nullptr; check("activate", d->Activate(__uuidof(IAudioClient2), CLSCTX_ALL, nullptr, (void**)&c));
  if (category >= 0) { AudioClientProperties p{}; p.cbSize = sizeof p; p.eCategory = (AUDIO_STREAM_CATEGORY)category; check("category", c->SetClientProperties(&p)); }
  WAVEFORMATEX* f; c->GetMixFormat(&f); check("initialize", c->Initialize(AUDCLNT_SHAREMODE_SHARED, 0, 2000000, 0, f, nullptr)); check("start", c->Start()); return c;
}
int wmain(int argc, wchar_t** argv) {
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  P<IMMDeviceEnumerator> e; check("enumerator", CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, IID_PPV_ARGS(&e)));
  if (argc > 1) {
    std::wstring how = argv[1]; if (how[1] == L'x') check("ours", CreateInstanceForWebRtc(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, IID_PPV_ARGS(&e))); EDataFlow flow = how[0] == L'c' ? eCapture : eRender;
    P<IMMDevice> d; ERole role = how[1] == L'm' ? eConsole : eCommunications;
    HRESULT hr = e->GetDefaultAudioEndpoint(flow, role, &d); if (FAILED(hr)) { printf("  no device %lx\n", hr); return 0; }
    if (how[1] == L'i') { LPWSTR id; d->GetId(&id); check("by id", e->GetDevice(id, &d)); }
    open(d.p, how.size() > 2 ? AudioCategory_Communications : -1); Sleep(1500); printf("  opened\n"); return 0;
  }
  P<IMMDevice> d; check("speaker", e->GetDefaultAudioEndpoint(eRender, eConsole, &d));
  open(d.p, -1);
  P<IAudioSessionManager2> m; check("manager", d->Activate(__uuidof(IAudioSessionManager2), CLSCTX_ALL, nullptr, (void**)&m));
  N n; check("notify", m->RegisterDuckNotification(L"", &n));
  wchar_t self[400]; GetModuleFileNameW(nullptr, self, 400);
  for (auto how : {L"rm", L"rr", L"ri", L"rx", L"rmc", L"ric", L"cm", L"cr", L"ci", L"cx", L"cmc", L"cic"}) {
    ducks = unducks = 0; std::wstring line = std::wstring(L"\"") + self + L"\" " + how;
    STARTUPINFOW s{sizeof s}; PROCESS_INFORMATION p{}; fflush(stdout);
    CreateProcessW(nullptr, line.data(), nullptr, nullptr, TRUE, 0, nullptr, nullptr, &s, &p); WaitForSingleObject(p.hProcess, 6000); Sleep(700);
    printf("%ls ducks %ld unducks %ld\n", how, ducks, unducks); fflush(stdout);
  }
}
