#ifndef RUNNER_WEBRTC_AUDIO_H_
#define RUNNER_WEBRTC_AUDIO_H_

// With echo cancellation on, WebRTC for Windows takes the microphone through the voice capture
// object of the system: 16 kHz, like a telephone, and with dropouts on professional sound cards.
// Without that object it takes the microphone in full quality and removes the echo itself.
//
// Call before the plugins are registered: WebRTC asks for the object once, when it starts.
// Returns false if there was nothing to change.
bool UseFullQualityMicrophone();

#endif  // RUNNER_WEBRTC_AUDIO_H_
