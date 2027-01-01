package space.koksha.koksha

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Environment
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Gives a file of the app to another program, a new version of the app itself to the system installer
 * (`lib/core/open_file.dart`), and tells where the files of the person are (`lib/core/storage/downloads.dart`).
 */
object FileOpener {
    fun attach(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "koksha/open").setMethodCallHandler { call, result ->
            if (call.method == "folders") return@setMethodCallHandler result.success(folders())
            if (call.method != "open") return@setMethodCallHandler result.notImplemented()
            try {
                open(context, File(call.argument<String>("path")!!), call.argument<String>("mime")!!)
                result.success(null)
            } catch (e: ActivityNotFoundException) {
                result.error("noApp", e.message, null)
            } catch (e: IllegalArgumentException) {
                result.error("file", e.message, null)
            }
        }
    }

    /**
     * The folders of the phone itself: what an app writes there the gallery and the file manager show. Before
     * Android 11 an app may not write there by itself, `null` then.
     */
    @Suppress("DEPRECATION")
    private fun folders(): Map<String, String>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        fun path(type: String) = Environment.getExternalStoragePublicDirectory(type).path
        return mapOf(
            "files" to path(Environment.DIRECTORY_DOWNLOADS),
            "pictures" to path(Environment.DIRECTORY_PICTURES),
        )
    }

    private fun open(context: Context, file: File, mime: String) {
        // The provider is declared by the plugin open_filex.
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileProvider.com.crazecoder.openfile", file)
        context.startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, mime)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }
}
