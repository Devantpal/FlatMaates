package com.flatmaates.flatmaates

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.flatmaates.flatmaates/notification_detection"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> {
                        val enabled = isNotificationListenerEnabled()
                        result.success(if (enabled) "ENABLED" else "DISABLED")
                    }
                    "openNotificationAccessSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SETTINGS_UNAVAILABLE", e.message, null)
                        }
                    }
                    "isDetectionEnabled" -> {
                        result.success(NotificationCandidateStore.isDetectionEnabled(this))
                    }
                    "setDetectionEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        NotificationCandidateStore.setDetectionEnabled(this, enabled)
                        result.success(true)
                    }
                    "drainPendingCandidates" -> {
                        val store = NotificationCandidateStore(this)
                        try {
                            result.success(store.drainPendingCandidates())
                        } finally {
                            store.close()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val expected = ComponentName(this, FlatMaatesNotificationListenerService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            if (nm != null) {
                return nm.isNotificationListenerAccessGranted(expected)
            }
        }
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        val expectedFlat = expected.flattenToString()
        return flat.split(":").any { it.equals(expectedFlat, ignoreCase = true) }
    }
}
