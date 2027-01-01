//! Android: the plugin gives the sound to `PhoneVoice.kt`, which passes it here.

use jni_sys::{JNIEnv, jint, jobject};

/// `PhoneVoice.kt` joins the plugin by itself when it is told to (`microphone.dart`).
pub fn open() -> bool {
    true
}

/// `PhoneVoice.processVoice(buffer, frames)`: the samples of the first channel in place, 10 ms.
///
/// # Safety
/// Called by Java: `env` is of this thread, `buffer` is a direct buffer that nobody else touches
/// until the return.
#[unsafe(no_mangle)]
pub unsafe extern "system" fn Java_space_koksha_koksha_PhoneVoice_processVoice(
    env: *mut JNIEnv,
    _this: jobject,
    buffer: jobject,
    frames: jint,
) {
    // SAFETY: see above; the system itself tells how long the buffer is.
    let samples = unsafe {
        let call = &(**env).v1_4;
        let start = (call.GetDirectBufferAddress)(env, buffer).cast::<f32>();
        let most = (call.GetDirectBufferCapacity)(env, buffer) / size_of::<f32>() as i64;
        let frames = i64::from(frames).min(most);
        if start.is_null() || !start.is_aligned() || frames <= 0 {
            return;
        }
        std::slice::from_raw_parts_mut(start, frames as usize)
    };
    super::process(samples);
}
