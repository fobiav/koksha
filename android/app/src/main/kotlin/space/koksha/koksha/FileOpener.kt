package space.koksha.koksha

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Gives a file of the app to another program, a new version of the app itself to the system installer
 * (`lib/core/open_file.dart`).
 */
object FileOpener {
    fun attach(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "koksha/open").setMethodCallHandler { call, result ->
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
