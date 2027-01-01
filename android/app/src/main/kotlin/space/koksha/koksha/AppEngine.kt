package space.koksha.koksha

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/** The only Flutter engine of the app: the window and [ConnectionService] share it, so messages keep coming without the window. */
object AppEngine {
    private var engine: FlutterEngine? = null

    fun get(context: Context): FlutterEngine =
        engine ?: FlutterEngine(context.applicationContext).also { created ->
            engine = created
            created.addEngineLifecycleListener(
                object : FlutterEngine.EngineLifecycleListener {
                    override fun onPreEngineRestart() = Unit

                    override fun onEngineWillDestroy() {
                        engine = null
                        Connection.detach()
                        PhoneCall.detach(context.applicationContext)
                        PhoneScreen.detach(context.applicationContext)
                        PhoneRecorder.detach()
                    }
                },
            )
            Connection.attach(context.applicationContext, created.dartExecutor.binaryMessenger)
            FileOpener.attach(context.applicationContext, created.dartExecutor.binaryMessenger)
            PhoneCall.attach(context.applicationContext, created.dartExecutor.binaryMessenger)
            PhoneScreen.attach(context.applicationContext, created.dartExecutor.binaryMessenger)
            PhoneVoice.attach(created.dartExecutor.binaryMessenger)
            PhoneCamera.attach(context.applicationContext, created.dartExecutor.binaryMessenger)
            PhoneRecorder.attach(created.dartExecutor.binaryMessenger)
        }

    /** Run the app without a window, if it does not run yet. */
    fun run(context: Context) {
        val dart = get(context).dartExecutor
        if (!dart.isExecutingDart) dart.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
    }
}
