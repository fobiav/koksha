package space.koksha.koksha

import android.annotation.SuppressLint
import android.graphics.Matrix
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaRecorder
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import android.view.Surface
import com.cloudwebrtc.webrtc.FlutterWebRTCPlugin
import com.cloudwebrtc.webrtc.utils.EglUtils
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.webrtc.EglBase
import org.webrtc.GlRectDrawer
import org.webrtc.VideoFrame
import org.webrtc.VideoFrameDrawer
import org.webrtc.VideoSink
import org.webrtc.VideoTrack
import java.nio.ByteBuffer
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max
import kotlin.math.min

/**
 * Video messages, the link with `lib/core/video_recorder.dart`: the middle of the camera picture as a
 * square, with the microphone.
 */
object PhoneRecorder {
    private var now: Recording? = null

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, "koksha/record").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val track = FlutterWebRTCPlugin.sharedSingleton?.getLocalTrack(call.argument<String>("track") ?: "")?.track
                    try {
                        check(now == null) { "a recording is already running" }
                        now = Recording(call.argument<String>("path")!!, checkNotNull(track as? VideoTrack) { "no camera" })
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("record", e.message, null)
                    }
                }
                "stop" -> stop { error -> if (error == null) result.success(null) else result.error("record", error, null) }
                else -> result.notImplemented()
            }
        }
    }

    fun detach() = stop { }

    private fun stop(done: (String?) -> Unit) {
        val recording = now ?: return done("nothing is being recorded")
        now = null
        recording.stop(done)
    }
}

private const val TAG = "PhoneRecorder"
private const val SIDE = 400
private const val VIDEO_BITS = 1_200_000
private const val SOUND_BITS = 96_000
private const val RATE = 48_000

/** Bytes of a sample: 16 bits, one channel. */
private const val SAMPLE = 2

/** Codecs that do not end by themselves are not waited for longer. */
private const val PATIENCE_MS = 3000L

/** One recording: pictures and sounds have a thread each, [Output] puts them into the file. */
private class Recording(path: String, private val camera: VideoTrack) : VideoSink {
    private val main = Handler(Looper.getMainLooper())
    private val output = Output(path)
    private val pictures = HandlerThread("record-pictures").apply { start() }
    private val sounds = HandlerThread("record-sounds").apply { start() }
    private val onPictures = Handler(pictures.looper)

    private val video: MediaCodec
    private val surface: Surface
    private val audio: MediaCodec
    private val microphone: AudioRecord

    /** When the first picture came, ns: the file begins with it. */
    @Volatile private var began = 0L

    @Volatile private var stopping = false

    /** Told once how it ended. */
    private var done: ((String?) -> Unit)? = null
    private var ended = false
    private var failure: String? = null

    // What came first is given back if the rest does not open.
    private val opened = ArrayList<() -> Unit>()

    @SuppressLint("MissingPermission") // Asked for by the interface before.
    private fun microphone(): AudioRecord {
        val least = AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        return AudioRecord(
            MediaRecorder.AudioSource.CAMCORDER,
            RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
            max(least, RATE * SAMPLE / 5),
        )
    }

    // --- pictures ---

    private val drawing = AtomicBoolean()
    private var egl: EglBase? = null
    private val drawer = GlRectDrawer()
    private val frames = VideoFrameDrawer()

    /** From the thread of the camera; a picture that comes while another one is drawn is left out. */
    override fun onFrame(frame: VideoFrame) {
        if (stopping || !drawing.compareAndSet(false, true)) return
        frame.retain()
        val at = System.nanoTime()
        val posted = onPictures.post {
            try {
                if (!stopping) draw(frame, at)
            } catch (e: Exception) {
                end(e)
            } finally {
                frame.release()
                drawing.set(false)
            }
        }
        if (!posted) frame.release()
    }

    private fun draw(frame: VideoFrame, at: Long) {
        val egl = egl ?: EglBase.create(EglUtils.getRootEglBaseContext(), EglBase.CONFIG_RECORDABLE).also {
            egl = it
            it.createSurface(surface)
            it.makeCurrent()
        }
        if (began == 0L) began = at
        val side = min(frame.rotatedWidth, frame.rotatedHeight).toFloat()
        val middle = Matrix().apply {
            setScale(side / frame.rotatedWidth, side / frame.rotatedHeight, 0.5f, 0.5f)
        }
        frames.drawFrame(frame, drawer, middle, 0, 0, SIDE, SIDE)
        egl.swapBuffers(at - began)
    }

    // --- codecs ---

    /** What a codec has made goes to the file. */
    private open inner class Taken(private val track: Int) : MediaCodec.Callback() {
        override fun onInputBufferAvailable(codec: MediaCodec, index: Int) = Unit

        override fun onOutputFormatChanged(codec: MediaCodec, format: MediaFormat) = output.add(track, format)

        override fun onOutputBufferAvailable(codec: MediaCodec, index: Int, info: MediaCodec.BufferInfo) {
            val last = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            try {
                codec.getOutputBuffer(index)?.let { output.write(track, it, info) }
                codec.releaseOutputBuffer(index, false)
                if (last && output.ended(track)) end(null)
            } catch (e: Exception) {
                end(e)
            }
        }

        override fun onError(codec: MediaCodec, e: MediaCodec.CodecException) = end(e)
    }

    private inner class Spoken : Taken(1) {
        private var samples = 0L
        private var offset = -1L
        private var ended = false

        override fun onInputBufferAvailable(codec: MediaCodec, index: Int) {
            if (ended) return
            try {
                val buffer = codec.getInputBuffer(index) ?: return
                val size = min(buffer.capacity(), 1024 * SAMPLE)
                var read: Int
                // What is heard before the first picture is not needed.
                do {
                    read = microphone.read(buffer, size)
                } while (read > 0 && began == 0L && !stopping)
                check(read >= 0 || stopping) { "the microphone stopped: $read" }
                if (stopping) {
                    ended = true
                    return codec.queueInputBuffer(index, 0, 0, time(), MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                }
                if (offset < 0) offset = max(0, (System.nanoTime() - began) / 1000 - micros(read / SAMPLE.toLong()))
                codec.queueInputBuffer(index, 0, read, time(), 0)
                samples += read / SAMPLE
            } catch (e: Exception) {
                end(e)
            }
        }

        private fun micros(samples: Long) = samples * 1_000_000 / RATE

        /** By the number of samples: the clock would make gaps. */
        private fun time() = max(0, offset) + micros(samples)
    }

    // After everything else: the camera and the codecs call at once.
    init {
        try {
            video = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC).also { opened += it::release }
            val picture = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, SIDE, SIDE).apply {
                setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
                setInteger(MediaFormat.KEY_BIT_RATE, VIDEO_BITS)
                setInteger(MediaFormat.KEY_FRAME_RATE, 30)
                setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
            }
            video.setCallback(Taken(0), onPictures)
            video.configure(picture, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            surface = video.createInputSurface().also { opened += it::release }

            audio = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC).also { opened += it::release }
            val sound = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, 1).apply {
                setInteger(MediaFormat.KEY_BIT_RATE, SOUND_BITS)
                setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            }
            audio.setCallback(Spoken(), Handler(sounds.looper))
            audio.configure(sound, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)

            microphone = microphone().also { opened += it::release }
            check(microphone.state == AudioRecord.STATE_INITIALIZED) { "the microphone did not open" }
            microphone.startRecording()
            video.start()
            audio.start()
            camera.addSink(this)
        } catch (e: Exception) {
            close()
            pictures.quitSafely()
            throw e
        }
    }

    // --- the end ---

    fun stop(done: (String?) -> Unit) {
        camera.removeSink(this)
        onPictures.post {
            this.done = done
            stopping = true
            when {
                ended -> tell()
                began == 0L -> end(IllegalStateException("the camera gave no picture"))
                else -> {
                    onPictures.postDelayed({ end(IllegalStateException("the codecs did not end")) }, PATIENCE_MS)
                    video.signalEndOfInputStream()
                }
            }
        }
    }

    /** From any thread; what comes after the first time does not matter. */
    private fun end(error: Exception?) {
        onPictures.post {
            if (ended) return@post
            ended = true
            stopping = true
            error?.let { Log.w(TAG, "the recording failed", it) }
            failure = error?.let { it.message ?: it.javaClass.simpleName }
            close()
            tell()
        }
    }

    private fun tell() {
        val told = done ?: return
        done = null
        main.post { told(failure) }
        pictures.quitSafely()
    }

    private fun close() {
        // The sound thread may wait for the microphone.
        sounds.quitSafely()
        sounds.join()
        frames.release()
        drawer.release()
        egl?.release()
        egl = null
        opened.asReversed().forEach { runCatching(it) }
        opened.clear()
        runCatching { output.close() }.onFailure { failure = failure ?: "the file was not finished: ${it.message}" }
    }
}

/** The file: it begins when both the picture and the sound are known, what comes earlier waits. */
private class Output(path: String) {
    private class Piece(val track: Int, val data: ByteBuffer, val info: MediaCodec.BufferInfo)

    private val file = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    private val tracks = HashMap<Int, Int>()
    private val waiting = ArrayList<Piece>()
    private val finished = HashSet<Int>()
    private var closed = false

    @Synchronized
    fun add(track: Int, format: MediaFormat) {
        if (closed || track in tracks) return
        tracks[track] = file.addTrack(format)
        if (tracks.size < 2) return
        file.start()
        waiting.forEach { file.writeSampleData(tracks.getValue(it.track), it.data, it.info) }
        waiting.clear()
    }

    @Synchronized
    fun write(track: Int, data: ByteBuffer, info: MediaCodec.BufferInfo) {
        // What the codec is set up with is in the format already.
        if (closed || info.size == 0 || info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) return
        if (tracks.size == 2) return file.writeSampleData(tracks.getValue(track), data, info)
        val copy = ByteBuffer.allocateDirect(info.size)
        data.position(info.offset).limit(info.offset + info.size)
        copy.put(data).flip()
        waiting += Piece(track, copy, MediaCodec.BufferInfo().apply { set(0, info.size, info.presentationTimeUs, info.flags) })
    }

    /** Whether both have come to the end. */
    @Synchronized
    fun ended(track: Int): Boolean {
        finished += track
        return finished.size == 2
    }

    @Synchronized
    fun close() {
        if (closed) return
        closed = true
        try {
            check(tracks.size == 2) { "the picture or the sound did not come" }
            file.stop()
        } finally {
            file.release()
        }
    }
}
