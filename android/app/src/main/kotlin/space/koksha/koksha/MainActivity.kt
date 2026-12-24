package space.koksha.koksha

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    /** "Back" with nothing left to close: the app goes to the background and a call goes on. */
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }
}
