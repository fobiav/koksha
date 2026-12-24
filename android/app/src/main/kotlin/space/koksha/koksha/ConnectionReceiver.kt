package space.koksha.koksha

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** The phone was restarted, the app was updated, or it is time to look at the connection. */
class ConnectionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        if (!Connection.enabled(app)) return
        Connection.scheduleCheck(app)
        if (ConnectionService.running) Connection.check(app) else ConnectionService.start(app)
    }
}
