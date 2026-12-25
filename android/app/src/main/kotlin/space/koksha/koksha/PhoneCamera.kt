package space.koksha.koksha

import android.content.Context
import android.graphics.Rect
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.Range
import android.view.Surface
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.webrtc.Camera2Capturer
import org.webrtc.CameraEnumerationAndroid
import org.webrtc.CameraVideoCapturer
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * The cameras of the phone in a call, the link with `lib/core/calls/phone_camera.dart`.
 *
 * All lenses of a side are one zoom, 1 is the main lens. Many phones show the back lenses as one
 * camera and change the lens themselves by the zoom; others show each lens as a camera, then the
 * camera is changed here. The call goes on meanwhile: the track stays the same.
 */
object PhoneCamera {
    private const val TAG = "PhoneCamera"

    /** Further it is only a blur. */
    private const val ZOOM_MAX = 20f

    /**
     * One camera: its own zoom [min]..[max] looks like the zoom [base] times larger. [stops] are
     * zooms with a lens of their own.
     */
    private class Lens(val id: String, val base: Float, val min: Float, val max: Float, val stops: List<Float>) {
        val from get() = base * min
        val to get() = base * max
    }

    /** What is on now, for one video track. */
    private class Active(val track: String, var front: Boolean, var lens: Lens, var zoom: Float) {
        var switching = false

        /** Asked for while the camera was being changed. */
        var next: Float? = null
    }

    private val main = Handler(Looper.getMainLooper())
    private val sides = HashMap<Boolean, List<Lens>>()
    private var active: Active? = null
    private lateinit var manager: CameraManager

    fun attach(context: Context, messenger: BinaryMessenger) {
        manager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        MethodChannel(messenger, "koksha/camera").setMethodCallHandler { call, result ->
            val track = call.argument<String>("track")
            val capturer = track?.let(Webrtc::capturer) as? Camera2Capturer
            // An old phone without the newer camera interface, or the camera is off already.
            if (track == null || capturer == null) return@setMethodCallHandler result.success(null)
            try {
                val now = active(track, capturer) ?: return@setMethodCallHandler result.success(null)
                when (call.method) {
                    "state" -> result.success(state(now))
                    "zoom" -> {
                        zoom(now, capturer, (call.argument<Double>("zoom") ?: 1.0).toFloat())
                        result.success(state(now))
                    }
                    "flip" -> flip(now, capturer) { result.success(state(now)) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                Log.w(TAG, "${call.method} failed", e)
                result.success(null)
            }
        }
    }

    private fun state(a: Active): Map<String, Any> {
        val lenses = lenses(a.front)
        return mapOf(
            "front" to a.front,
            "zoom" to a.zoom.toDouble(),
            "min" to lenses.first().from.toDouble(),
            "max" to min(lenses.last().to, ZOOM_MAX).toDouble(),
            "stops" to lenses.flatMap { it.stops }.map { it.toDouble() }.sorted(),
            "canFlip" to lenses(!a.front).isNotEmpty(),
        )
    }

    private fun active(track: String, capturer: Camera2Capturer): Active? {
        active?.takeIf { it.track == track }?.let { return it }
        val id = Webrtc.field(capturer, "cameraName") as? String ?: return null
        val front = isFront(id)
        val lens = lenses(front).let { all -> all.firstOrNull { it.id == id } ?: all.firstOrNull() } ?: return null
        return Active(track, front, lens, lens.base).also { active = it }
    }

    // --- what the phone has ---

    private fun isFront(id: String) =
        manager.getCameraCharacteristics(id).get(CameraCharacteristics.LENS_FACING) == CameraMetadata.LENS_FACING_FRONT

    /** The narrower the picture, the greater the number. */
    private fun reach(c: CameraCharacteristics): Float? {
        val focal = c.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)?.firstOrNull() ?: return null
        val width = c.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)?.width ?: return null
        return if (focal > 0 && width > 0) focal / width else null
    }

    /** Not a depth or a macro sensor. */
    private fun isOrdinary(c: CameraCharacteristics): Boolean {
        val can = c.get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES) ?: return false
        val sizes = c.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)?.getOutputSizes(SurfaceTexture::class.java)
        return CameraMetadata.REQUEST_AVAILABLE_CAPABILITIES_BACKWARD_COMPATIBLE in can &&
            sizes.orEmpty().any { it.width >= 1280 && it.height >= 720 }
    }

    private fun zoomRange(c: CameraCharacteristics): Range<Float> {
        val own = if (Build.VERSION.SDK_INT >= 30) c.get(CameraCharacteristics.CONTROL_ZOOM_RATIO_RANGE) else null
        return own ?: Range(1f, max(1f, c.get(CameraCharacteristics.SCALER_AVAILABLE_MAX_DIGITAL_ZOOM) ?: 1f))
    }

    /** The cameras of a side from the widest one. */
    private fun lenses(front: Boolean): List<Lens> = sides.getOrPut(front) {
        val all = manager.cameraIdList.filter { isFront(it) == front }.map { it to manager.getCameraCharacteristics(it) }
        // The system puts the main one first.
        val (mainId, first) = all.firstOrNull { isOrdinary(it.second) } ?: return@getOrPut emptyList()
        val unit = reach(first) ?: 1f
        val range = zoomRange(first)
        // Lenses hidden behind the main camera: it changes them by the zoom itself.
        val hidden = if (Build.VERSION.SDK_INT >= 30) first.physicalCameraIds else emptySet()
        val inside = hidden
            .mapNotNull { id -> runCatching { reach(manager.getCameraCharacteristics(id)) }.getOrNull() }
            .map { it / unit }
            .filter { it >= 1.3f && it < range.upper }
        val wide = listOfNotNull(range.lower.takeIf { it < 0.95f })
        val lens = Lens(mainId, 1f, range.lower, range.upper, distinct(wide + 1f + inside))
        val others = all.filter { it.first != mainId && isOrdinary(it.second) }.mapNotNull { (id, c) ->
            val base = (reach(c) ?: return@mapNotNull null) / unit
            // The same view as of the main one, or a view the main one gives itself.
            val needed = if (base < 1) base < min(0.9f, lens.min * 0.95f) else base > 1.3f && inside.isEmpty()
            if (needed) Lens(id, base, 1f, zoomRange(c).upper, listOf(base)) else null
        }
        val kept = others.groupBy { (it.base * 5).roundToInt() }.map { it.value.first() }
        val result = (kept + lens).sortedBy { it.from }
        if (result.sumOf { it.stops.size } > 1 || lens.max < 2f) return@getOrPut result
        // One lens: a digital step is still handy.
        listOf(Lens(lens.id, lens.base, lens.min, lens.max, lens.stops + 2f))
    }

    private fun distinct(stops: List<Float>): List<Float> =
        stops.sorted().fold(emptyList()) { kept, z -> if (kept.isNotEmpty() && z - kept.last() < 0.2f) kept else kept + z }

    // --- changes ---

    private fun zoom(a: Active, capturer: Camera2Capturer, asked: Float) {
        val lenses = lenses(a.front)
        val z = asked.coerceIn(lenses.first().from, min(lenses.last().to, ZOOM_MAX))
        a.zoom = z
        if (a.switching) {
            a.next = z
            return
        }
        var lens = lenses.lastOrNull { z >= it.from * 0.99f } ?: lenses.first()
        // Near the border the camera would be changed back and forth.
        if (lens.from < a.lens.from && z > a.lens.from * 0.93f) lens = a.lens
        if (lens.id == a.lens.id) {
            apply(capturer, ratio(lens, z))
        } else {
            open(a, capturer, a.front, lens) { }
        }
    }

    private fun ratio(lens: Lens, zoom: Float) = (zoom / lens.base).coerceIn(lens.min, lens.max)

    private fun flip(a: Active, capturer: Camera2Capturer, done: () -> Unit) {
        val other = lenses(!a.front)
        if (a.switching || other.isEmpty()) return done()
        a.zoom = 1f
        open(a, capturer, !a.front, other.first { it.base == 1f }, done)
    }

    private fun open(a: Active, capturer: Camera2Capturer, front: Boolean, lens: Lens, done: () -> Unit) {
        a.switching = true
        fun finish(opened: Boolean) = main.post {
            a.switching = false
            if (opened) {
                a.front = front
                a.lens = lens
            }
            val z = a.next ?: a.zoom
            a.next = null
            // The new camera begins with its own 1.
            runCatching { zoom(a, capturer, if (opened) z else a.lens.base) }
                .onFailure { Log.w(TAG, "zoom failed", it) }
            done()
        }
        capturer.switchCamera(
            object : CameraVideoCapturer.CameraSwitchHandler {
                override fun onCameraSwitchDone(front: Boolean) {
                    finish(true)
                }

                override fun onCameraSwitchError(error: String?) {
                    Log.w(TAG, "the camera was not changed: $error")
                    finish(false)
                }
            },
            lens.id,
        )
    }

    /** Repeats what `Camera2Session` asks of the camera, with a zoom. */
    private fun apply(capturer: Camera2Capturer, ratio: Float) {
        val session = Webrtc.field(capturer, "currentSession") ?: return
        val device = Webrtc.field(session, "cameraDevice") as? CameraDevice ?: return
        val capture = Webrtc.field(session, "captureSession") as? CameraCaptureSession ?: return
        val surface = Webrtc.field(session, "surface") as? Surface ?: return
        val format = Webrtc.field(session, "captureFormat") as? CameraEnumerationAndroid.CaptureFormat ?: return
        val unit = Webrtc.field(session, "fpsUnitFactor") as? Int ?: return
        val thread = Webrtc.field(session, "cameraThreadHandler") as? Handler ?: return
        val request = device.createCaptureRequest(CameraDevice.TEMPLATE_RECORD).apply {
            set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, Range(format.framerate.min / unit, format.framerate.max / unit))
            set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
            set(CaptureRequest.CONTROL_AE_LOCK, false)
            set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
            addTarget(surface)
        }
        val c = manager.getCameraCharacteristics(device.id)
        if (Build.VERSION.SDK_INT >= 30 && c.get(CameraCharacteristics.CONTROL_ZOOM_RATIO_RANGE) != null) {
            request.set(CaptureRequest.CONTROL_ZOOM_RATIO, ratio)
        } else if (abs(ratio - 1f) > 0.001f) {
            val whole = c.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE) ?: return
            val (w, h) = (whole.width() / ratio / 2).toInt() to (whole.height() / ratio / 2).toInt()
            val (x, y) = whole.width() / 2 to whole.height() / 2
            request.set(CaptureRequest.SCALER_CROP_REGION, Rect(x - w, y - h, x + w, y + h))
        }
        capture.setRepeatingRequest(request.build(), null, thread)
    }
}
