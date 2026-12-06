package com.example.find_job_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private var notificationPermissionResult: MethodChannel.Result? = null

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "findjob/demo_notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isScheduled" -> result.success(DemoNotificationReceiver.isScheduled(this))
                    "stop" -> {
                        DemoNotificationReceiver.cancel(this)
                        result.success(null)
                    }
                    "requestNotifications" -> requestNotificationAccess(result)
                    "start", "showNow" -> {
                        try {
                            when {
                                !DemoNotificationReceiver.canNotify(this) ->
                                    result.success("notificationsDisabled")
                                call.method == "showNow" -> {
                                    DemoNotificationReceiver.show(this)
                                    result.success("shown")
                                }
                                !DemoNotificationReceiver.canSchedule(this) ->
                                    result.success("exactAlarmRequired")
                                else -> {
                                    DemoNotificationReceiver.schedule(this)
                                    result.success("scheduled")
                                }
                            }
                        } catch (error: SecurityException) {
                            result.error("permission_changed", error.message, null)
                        }
                    }
                    "openAlarmSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            startActivity(
                                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                                    .setData(Uri.fromParts("package", packageName, null)),
                            )
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestNotificationAccess(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            if (notificationPermissionResult != null) {
                result.error("permission_pending", null, null)
                return
            }
            notificationPermissionResult = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 52)
        } else {
            result.success(DemoNotificationReceiver.canNotify(this))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 52) {
            val result = notificationPermissionResult
            notificationPermissionResult = null
            result?.success(DemoNotificationReceiver.canNotify(this))
        }
    }
}
