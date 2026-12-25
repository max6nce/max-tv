package org.maxtv.max_tv

import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var device: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val tv = (resources.configuration.uiMode and Configuration.UI_MODE_TYPE_MASK) ==
            Configuration.UI_MODE_TYPE_TELEVISION || packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
        val pip = Build.VERSION.SDK_INT >= 26 &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
        device = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.maxtv/device")
        device?.setMethodCallHandler { call, result ->
            when (call.method) {
                "capabilities" -> result.success(mapOf("tv" to tv, "pip" to pip))
                "enter" -> {
                    val entered = if (pip && Build.VERSION.SDK_INT >= 26) {
                        runCatching {
                            enterPictureInPictureMode(PictureInPictureParams.Builder()
                                .setAspectRatio(Rational(16, 9)).build())
                        }.getOrDefault(false)
                    } else false
                    result.success(entered)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onPictureInPictureModeChanged(active: Boolean, config: Configuration) {
        super.onPictureInPictureModeChanged(active, config)
        device?.invokeMethod("changed", active)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        device?.setMethodCallHandler(null)
        device = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
