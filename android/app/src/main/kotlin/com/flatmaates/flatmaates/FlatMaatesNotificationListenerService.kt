package com.flatmaates.flatmaates

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Lightweight Android NotificationListenerService for Phase 9.1.
 * Captures minimal notification metadata locally on a background executor
 * without parsing payments, creating expenses, or making network calls.
 */
class FlatMaatesNotificationListenerService : NotificationListenerService() {

    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private var store: NotificationCandidateStore? = null

    override fun onCreate() {
        super.onCreate()
        store = NotificationCandidateStore(applicationContext)
    }

    override fun onDestroy() {
        executor.shutdownNow()
        store?.close()
        store = null
        super.onDestroy()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        if (sbn.isOngoing) return
        if (!NotificationCandidateStore.isDetectionEnabled(applicationContext)) return

        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: ""

        if (title.isBlank() && text.isBlank()) return

        val key = sbn.key ?: "${pkg}:${sbn.id}"
        val postedAtMs = sbn.postTime
        val receivedAtMs = System.currentTimeMillis()

        executor.execute {
            try {
                val targetStore = store ?: NotificationCandidateStore(applicationContext).also {
                    store = it
                }
                targetStore.insertCandidate(
                    packageName = pkg,
                    notificationKey = key,
                    title = title,
                    body = text,
                    postedAtMs = postedAtMs,
                    receivedAtMs = receivedAtMs
                )
            } catch (_: Throwable) {
                // Never crash the Android notification listener process.
            }
        }
    }
}
