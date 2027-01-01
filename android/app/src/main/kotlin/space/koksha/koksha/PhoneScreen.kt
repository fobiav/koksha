package space.koksha.koksha

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.PowerManager
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The screen during a call, the link with `lib/core/calls/screen_awake.dart`: it does not turn off by
 * itself, but does at the ear, so that a cheek presses nothing.
 */
object PhoneScreen {
    private var on = false
    private var window: Activity? = null
    private var ear: PowerManager.WakeLock? = null
    private var listener: Any? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "koksha/screen").setMethodCallHandler { call, result ->
            if (call.method == "keepOn") {
                keep(context, call.arguments as? Boolean ?: false)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    fun detach(context: Context) = keep(context, false)

    /** A call may begin before the window is there and go on after it is gone. */
    fun window(activity: Activity) {
        window = activity
        show()
    }

    fun windowGone(activity: Activity) {
        if (window === activity) window = null
    }

    private fun show() {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        window?.window?.run { if (on) addFlags(flag) else clearFlags(flag) }
    }

    private fun keep(context: Context, keep: Boolean) {
        if (keep == on) return
        on = keep
        show()
        // Where the sound goes is known only since Android 12.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (keep) {
            val changed = AudioManager.OnCommunicationDeviceChangedListener { atEar(context, it) }
            listener = changed
            audio.addOnCommunicationDeviceChangedListener(context.mainExecutor, changed)
            atEar(context, audio.communicationDevice)
        } else {
            (listener as? AudioManager.OnCommunicationDeviceChangedListener)
                ?.let(audio::removeOnCommunicationDeviceChangedListener)
            listener = null
            atEar(context, null)
        }
    }

    /** The sensor of the phone turns the screen off only while the voice comes from the earpiece. */
    @SuppressLint("WakelockTimeout") // Held as long as the call goes on, and only then.
    private fun atEar(context: Context, device: AudioDeviceInfo?) {
        val wanted = on && device?.type == AudioDeviceInfo.TYPE_BUILTIN_EARPIECE
        if (wanted == (ear?.isHeld == true)) return
        if (!wanted) {
            ear?.release(PowerManager.RELEASE_FLAG_WAIT_FOR_NO_PROXIMITY)
            ear = null
            return
        }
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val kind = PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK
        if (!power.isWakeLockLevelSupported(kind)) return
        ear = power.newWakeLock(kind, "koksha:ear").apply { acquire() }
    }
}
