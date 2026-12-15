package com.example.base.finanace_tracker

import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// The fingerprint prompt needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "finance_tracker/screen_privacy",
        ).setMethodCallHandler { call, result ->
            if (call.method == "hidePreview") {
                hidePreview(call.arguments as Boolean)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    /** Hides the app's content in the list of recent apps. */
    private fun hidePreview(hide: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(!hide)
        } else if (hide) {
            // Older versions have only this flag, which also blocks screenshots.
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
