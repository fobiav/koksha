package space.koksha.koksha

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** The link with `lib/core/notifications/connection.dart` and what is remembered between starts. */
object Connection {
    /** The system does not wake a sleeping phone more often than once in nine minutes. */
    private const val CHECK_EVERY = 9 * 60 * 1000L

    /** Enough to notice a dead connection and to connect again. */
    private const val CHECK_TIME = 15 * 1000L

    private var channel: MethodChannel? = null
    private var wake: PowerManager.WakeLock? = null

    private fun prefs(context: Context) = context.getSharedPreferences("connection", Context.MODE_PRIVATE)

    fun enabled(context: Context) = prefs(context).getBoolean("on", false)

    fun title(context: Context) = prefs(context).getString("title", null) ?: "Koksha"

    fun channelName(context: Context) = prefs(context).getString("channel", null) ?: "Koksha"

    fun attach(context: Context, messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "koksha/connection").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        prefs(context).edit()
                            .putBoolean("on", true)
                            .putString("title", call.argument<String>("title"))
                            .putString("channel", call.argument<String>("channel"))
                            .apply()
                        ConnectionService.start(context)
                        result.success(null)
                    }
                    "stop" -> {
                        prefs(context).edit().putBoolean("on", false).putBoolean("asked", false).apply()
                        ConnectionService.stop(context)
                        result.success(null)
                    }
                    "askBattery" -> {
                        askBattery(context)
                        result.success(null)
                    }
                    "openSettings" -> {
                        openSettings(context)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun detach() {
        channel = null
    }

    /** The person swiped the app away. */
    fun closed() {
        channel?.invokeMethod("closed", null)
    }

    /** Let the app look at its connection while the phone sleeps. */
    fun check(context: Context) {
        val lock = wake ?: (context.getSystemService(Context.POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "koksha:connection")
            .apply { setReferenceCounted(false) }
            .also { wake = it }
        lock.acquire(CHECK_TIME)
        channel?.invokeMethod("check", null)
    }

    private fun alarm(context: Context) = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, ConnectionReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun scheduleCheck(context: Context) {
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + CHECK_EVERY,
            alarm(context),
        )
    }

    fun cancelCheck(context: Context) =
        (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarm(context))

    /** The page where the notification "connected" can be turned off; the service goes on without it. */
    private fun openSettings(context: Context) {
        val page = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, ConnectionService.CHANNEL)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}"))
        }
        runCatching { context.startActivity(page.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
    }

    /** Ask once: without this permission a sleeping phone cuts the app off the network. */
    @SuppressLint("BatteryLife")
    private fun askBattery(context: Context) {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        if (prefs(context).getBoolean("asked", false) || power.isIgnoringBatteryOptimizations(context.packageName)) return
        prefs(context).edit().putBoolean("asked", true).apply()
        val ask = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:${context.packageName}"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        // Some firmware has no such window.
        runCatching { context.startActivity(ask) }
    }
}
