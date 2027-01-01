package space.koksha.koksha

import com.cloudwebrtc.webrtc.FlutterWebRTCPlugin
import com.cloudwebrtc.webrtc.audio.AudioProcessingAdapter
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer

/**
 * The microphone of a call goes through the core (`rust/src/mic/call/phone.rs`), the link with
 * `lib/core/calls/microphone.dart`.
 */
object PhoneVoice : AudioProcessingAdapter.ExternalAudioFrameProcessing {
    /** The plugin the sound is taken from: after a restart of the engine there is another one. */
    private var joined: AudioProcessingAdapter? = null

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, "koksha/voice").setMethodCallHandler { call, result ->
            if (call.method == "attach") result.success(join()) else result.notImplemented()
        }
    }

    /** Once the plugin has started its media library, that is, in a call. */
    private fun join(): Boolean {
        val microphone = FlutterWebRTCPlugin.sharedSingleton?.audioProcessingController?.capturePostProcessing ?: return false
        if (microphone !== joined) {
            System.loadLibrary("koksha_core")
            joined?.removeProcessor(this)
            microphone.addProcessor(this)
            joined = microphone
        }
        return true
    }

    // The core sees by itself what sound comes.
    override fun initialize(sampleRateHz: Int, numChannels: Int) = Unit

    override fun reset(newRate: Int) = Unit

    override fun process(numBands: Int, numFrames: Int, buffer: ByteBuffer) = processVoice(buffer, numFrames)

    private external fun processVoice(buffer: ByteBuffer, frames: Int)
}
