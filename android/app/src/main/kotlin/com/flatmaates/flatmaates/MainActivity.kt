package com.flatmaates.flatmaates

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.flatmaates.flatmaates/notification_detection"
    private var methodChannel: MethodChannel? = null
    private var candidateReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            if (!BuildConfig.ENABLE_NOTIFICATION_LISTENER) {
                when (call.method) {
                    "getPermissionStatus" -> result.success("NOT_AVAILABLE")
                    "openNotificationAccessSettings" -> result.success(false)
                    "isDetectionEnabled" -> result.success(false)
                    "setDetectionEnabled" -> result.success(false)
                    "drainPendingCandidates" -> result.success(emptyList<Map<String, Any>>())
                    else -> result.notImplemented()
                }
                return@setMethodCallHandler
            }
            when (call.method) {
                "getPermissionStatus" -> {
                    val enabled = isNotificationListenerEnabled()
                    if (enabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        try {
                            NotificationListenerService.requestRebind(
                                ComponentName(this, FlatMaatesNotificationListenerService::class.java)
                            )
                        } catch (_: Throwable) {
                            // Ignore if OS rejects rebind while already bound.
                        }
                    }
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

        if (BuildConfig.ENABLE_NOTIFICATION_LISTENER) {
            registerCandidateReceiver()
        }
    }

    override fun onDestroy() {
        unregisterCandidateReceiver()
        methodChannel = null
        super.onDestroy()
    }

    private fun registerCandidateReceiver() {
        if (candidateReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == FlatMaatesNotificationListenerService.ACTION_CANDIDATE_DETECTED) {
                    runOnUiThread {
                        methodChannel?.invokeMethod("onCandidateDetected", null)
                    }
                }
            }
        }
        candidateReceiver = receiver
        val filter = IntentFilter(FlatMaatesNotificationListenerService.ACTION_CANDIDATE_DETECTED)
        ContextCompat.registerReceiver(
            this,
            receiver,
            filter,
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
    }

    private fun unregisterCandidateReceiver() {
        val receiver = candidateReceiver ?: return
        try {
            unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
            // Already unregistered.
        }
        candidateReceiver = null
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
