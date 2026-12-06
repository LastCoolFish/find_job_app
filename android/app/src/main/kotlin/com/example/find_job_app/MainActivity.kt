package com.example.find_job_app

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "find_job/device_info")
            .setMethodCallHandler { call, result ->
                if (call.method != "getInfo") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                result.success(
                    mapOf(
                        "device_manufacturer" to Build.MANUFACTURER,
                        "device_model" to Build.MODEL,
                        "os_version" to Build.VERSION.RELEASE,
                        "locale" to Locale.getDefault().toLanguageTag(),
                        "timezone" to TimeZone.getDefault().id,
                    ),
                )
            }
    }
}
