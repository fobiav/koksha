package space.koksha.koksha

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

/**
 * Keeps the app alive without its window, so messages and calls come through the usual connection
 * to the person's own server. The system asks for a permanent notification in return.
 */
class ConnectionService : Service() {
    private val main = Handler(Looper.getMainLooper())

    /** The title of the notification that is there; another one after a change of the language. */
    private var shown: String? = null

    /** Wi-Fi instead of mobile data and back: the old connection is dead. */
    private val network = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            main.post { if (running) Connection.check(applicationContext) }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        connectivity().registerDefaultNetworkCallback(network)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Shown once: shown again, it would return after the person has swiped it away.
        val title = Connection.title(this)
        if (shown != title) try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(ID, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(ID, notification())
            }
        } catch (_: IllegalStateException) {
            // Not allowed from the background now: the next check tries again.
            stopSelf()
            return START_NOT_STICKY
        }
        shown = title
        if (!Connection.enabled(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        running = true
        Connection.scheduleCheck(applicationContext)
        AppEngine.run(this)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        Connection.closed()
    }

    override fun onDestroy() {
        running = false
        connectivity().unregisterNetworkCallback(network)
        super.onDestroy()
    }

    private fun connectivity() = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    private fun notification(): Notification {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, Connection.channelName(this), NotificationManager.IMPORTANCE_LOW)
                    .apply { setShowBadge(false) },
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_MIN)
        }
        val open = Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return builder
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(Connection.title(this))
            .setContentIntent(PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE))
            .setOngoing(true)
            .setShowWhen(false)
            .build()
    }

    companion object {
        private const val ID = 2
        private const val CHANNEL = "connection"

        var running = false
            private set

        fun start(context: Context) {
            val intent = Intent(context, ConnectionService::class.java)
            // The system may refuse to start it from the background: the next check or the next
            // opening of the app tries again.
            runCatching {
                when {
                    running || Build.VERSION.SDK_INT < Build.VERSION_CODES.O -> context.startService(intent)
                    else -> context.startForegroundService(intent)
                }
            }
        }

        fun stop(context: Context) {
            Connection.cancelCheck(context)
            context.stopService(Intent(context, ConnectionService::class.java))
        }
    }
}
