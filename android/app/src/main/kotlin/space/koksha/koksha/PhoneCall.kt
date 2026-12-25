package space.koksha.koksha

import android.annotation.SuppressLint
import android.content.Context
import android.media.projection.MediaProjection
import android.net.wifi.WifiManager
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import com.cloudwebrtc.webrtc.FlutterWebRTCPlugin
import com.cloudwebrtc.webrtc.GetUserMediaImpl
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.webrtc.VideoCapturer

/** What a call needs of the phone, the link with `lib/core/calls/phone_call.dart`. */
object PhoneCall {
    private const val TAG = "PhoneCall"

    private var channel: MethodChannel? = null
    private var cpu: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "koksha/call").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "awake" -> {
                        awake(context, call.arguments as? Boolean ?: false)
                        result.success(null)
                    }
                    "watchScreen" -> {
                        watchScreen(call.arguments as? String ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach(context: Context) {
        channel = null
        awake(context, false)
    }

    /**
     * With the screen off the processor falls asleep and Wi-Fi begins to doze: the camera and the
     * voice would stop. The screen itself may turn off.
     */
    @SuppressLint("WakelockTimeout") // Held as long as the call goes on, and only then.
    private fun awake(context: Context, on: Boolean) {
        if (on == (cpu?.isHeld == true)) return
        if (!on) {
            cpu?.release()
            wifi?.takeIf { it.isHeld }?.release()
            cpu = null
            wifi = null
            return
        }
        cpu = (context.getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "koksha:call")
            .apply { acquire() }
        // The newer low latency mode works only with the screen on.
        @Suppress("DEPRECATION")
        wifi = (context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager)
            ?.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "koksha:call")
            ?.apply { acquire() }
    }

    /** Tells when the system ends the sharing: from its own panel, or by locking the phone. */
    private fun watchScreen(track: String) {
        val projection = Webrtc.capturer(track)?.let { Webrtc.field(it, "mediaProjection") } as? MediaProjection
        if (projection == null) return Unit.also { Log.w(TAG, "the end of the sharing will not be noticed") }
        projection.registerCallback(
            object : MediaProjection.Callback() {
                override fun onStop() {
                    channel?.invokeMethod("screenStopped", track)
                }
            },
            Handler(Looper.getMainLooper()),
        )
    }
}

/** What the call libraries keep to themselves. */
internal object Webrtc {
    fun field(from: Any, name: String): Any? {
        var c: Class<*>? = from.javaClass
        while (c != null) {
            val f = c.declaredFields.firstOrNull { it.name == name }
            if (f != null) return f.apply { isAccessible = true }.get(from)
            c = c.superclass
        }
        return null
    }

    /** What the pictures of an own track come from. */
    fun capturer(track: String): VideoCapturer? = runCatching {
        val calls = FlutterWebRTCPlugin.sharedSingleton?.let { field(it, "methodCallHandler") }
        val media = calls?.let { field(it, "getUserMediaImpl") } as? GetUserMediaImpl
        media?.getCapturerInfo(track)?.capturer
    }.getOrNull()
}
