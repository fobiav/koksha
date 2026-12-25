// ears.exe <process> <milliseconds>: how loud the left and the right channel are of what a process
// (with its children) plays, dB. For `tool/calls_smoke.dart`, Windows 10 20348 and later.
//
//   cl /std:c++17 /EHsc tool\ears.cpp /Fe:ears.exe

#include <windows.h>
#include <audioclient.h>
#include <audioclientactivationparams.h>
#include <mmdeviceapi.h>
#include <wrl/implements.h>

#include <cmath>
#include <cstdio>
#include <cstdlib>

#pragma comment(lib, "mmdevapi.lib")
#pragma comment(lib, "ole32.lib")

using namespace Microsoft::WRL;

struct Done : RuntimeClass<RuntimeClassFlags<ClassicCom>, FtmBase, IActivateAudioInterfaceCompletionHandler> {
  HANDLE event = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  HRESULT STDMETHODCALLTYPE ActivateCompleted(IActivateAudioInterfaceAsyncOperation*) override {
    SetEvent(event);
    return S_OK;
  }
};

static void check(const char* what, HRESULT hr) {
  if (SUCCEEDED(hr)) return;
  fprintf(stderr, "%s: %lx\n", what, hr);
  exit(1);
}

int main(int argc, char** argv) {
  if (argc < 3) return 2;
  check("com", CoInitializeEx(nullptr, COINIT_MULTITHREADED));

  AUDIOCLIENT_ACTIVATION_PARAMS params{};
  params.ActivationType = AUDIOCLIENT_ACTIVATION_TYPE_PROCESS_LOOPBACK;
  params.ProcessLoopbackParams.TargetProcessId = strtoul(argv[1], nullptr, 10);
  params.ProcessLoopbackParams.ProcessLoopbackMode = PROCESS_LOOPBACK_MODE_INCLUDE_TARGET_PROCESS_TREE;
  PROPVARIANT packed{};
  packed.vt = VT_BLOB;
  packed.blob.cbSize = sizeof params;
  packed.blob.pBlobData = reinterpret_cast<BYTE*>(&params);

  auto done = Make<Done>();
  ComPtr<IActivateAudioInterfaceAsyncOperation> activation;
  check("activation", ActivateAudioInterfaceAsync(VIRTUAL_AUDIO_DEVICE_PROCESS_LOOPBACK, __uuidof(IAudioClient),
                                                  &packed, done.Get(), &activation));
  WaitForSingleObject(done->event, 5000);
  HRESULT result = E_FAIL;
  ComPtr<IUnknown> unknown;
  check("activation result", activation->GetActivateResult(&result, &unknown));
  check("activation result", result);
  ComPtr<IAudioClient> client;
  check("client", unknown.As(&client));

  WAVEFORMATEX format{WAVE_FORMAT_PCM, 2, 48000, 48000 * 4, 4, 16, 0};
  check("initialize", client->Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 2000000, 0, &format,
                                         nullptr));
  ComPtr<IAudioCaptureClient> capture;
  check("capture", client->GetService(IID_PPV_ARGS(&capture)));
  check("start", client->Start());

  // Silence gives no packets, so the time counts and not the samples.
  const ULONGLONG length = strtoul(argv[2], nullptr, 10), end = GetTickCount64() + length;
  double sum[2] = {0, 0};
  while (GetTickCount64() < end) {
    Sleep(10);
    UINT32 frames = 0;
    while (SUCCEEDED(capture->GetNextPacketSize(&frames)) && frames > 0) {
      BYTE* data = nullptr;
      DWORD flags = 0;
      check("buffer", capture->GetBuffer(&data, &frames, &flags, nullptr, nullptr));
      const auto* pcm = reinterpret_cast<const short*>(data);
      for (UINT32 i = 0; i < frames * 2 && !(flags & AUDCLNT_BUFFERFLAGS_SILENT); i++) {
        sum[i % 2] += std::pow(pcm[i] / 32768.0, 2);
      }
      capture->ReleaseBuffer(frames);
    }
  }
  const double samples = 48.0 * length;
  printf("%.1f %.1f\n", 10 * std::log10(sum[0] / samples + 1e-12), 10 * std::log10(sum[1] / samples + 1e-12));
}
