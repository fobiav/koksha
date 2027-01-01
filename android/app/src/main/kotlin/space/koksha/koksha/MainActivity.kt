package space.koksha.koksha

import android.content.Context
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine = AppEngine.get(context)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        PhoneScreen.window(this)
    }

    override fun onDestroy() {
        PhoneScreen.windowGone(this)
        super.onDestroy()
    }

    /** With the permanent connection the app goes on without its window. */
    override fun shouldDestroyEngineWithHost(): Boolean = !Connection.enabled(this)

    /** "Back" with nothing left to close: the app goes to the background and a call goes on. */
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }
}
