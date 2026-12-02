package com.flatmaates.flatmaates

import android.app.Notification
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Lightweight Android NotificationListenerService.
 * Applies strict source/package filtering and semantic validation locally
 * before storing normalized transaction candidates on-device.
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

    private fun debugLog(
        pkg: String,
        category: String?,
        postedAtMs: Long,
        created: Boolean,
        reason: String
    ) {
        val isDebuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (!isDebuggable) return
        Log.d(
            TAG,
            "pkg=$pkg category=${category ?: "none"} ts=$postedAtMs created=$created reason=$reason"
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return
        val notification = sbn.notification ?: return

        if (sbn.isOngoing) {
            debugLog(pkg, notification.category, sbn.postTime, false, "SKIPPED_ONGOING")
            return
        }
        if (!NotificationCandidateStore.isDetectionEnabled(applicationContext)) {
            debugLog(pkg, notification.category, sbn.postTime, false, "SKIPPED_DISABLED")
            return
        }
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) {
            debugLog(pkg, notification.category, sbn.postTime, false, "SKIPPED_GROUP_SUMMARY")
            return
        }

        val extras = notification.extras ?: return

        val title = (extras.getCharSequence(Notification.EXTRA_TITLE)
            ?: extras.getCharSequence(Notification.EXTRA_TITLE_BIG))
            ?.toString()
            ?.trim()
            ?: ""

        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.mapNotNull { it?.toString()?.trim() }
            ?.filter { it.isNotEmpty() }
            ?.joinToString("\n")
            ?: ""

        val primaryBody = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)
            ?: if (textLines.isNotEmpty()) textLines else null
            ?: extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT))
            ?.toString()
            ?.trim()
            ?: ""

        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)
            ?.toString()
            ?.trim()
            ?: ""

        val body = when {
            primaryBody.isEmpty() -> subText
            subText.isNotEmpty() && !primaryBody.contains(subText, ignoreCase = true) ->
                "$primaryBody • $subText"
            else -> primaryBody
        }

        if (title.isBlank() && body.isBlank()) {
            debugLog(pkg, notification.category, sbn.postTime, false, "SKIPPED_EMPTY")
            return
        }
        if (!shouldCapture(pkg, title, body)) {
            debugLog(pkg, notification.category, sbn.postTime, false, "SKIPPED_FILTER")
            return
        }

        val key = sbn.key ?: "${pkg}:${sbn.id}"
        val postedAtMs = sbn.postTime
        val receivedAtMs = System.currentTimeMillis()

        executor.execute {
            try {
                val targetStore = store ?: NotificationCandidateStore(applicationContext).also {
                    store = it
                }
                val inserted = targetStore.insertCandidate(
                    packageName = pkg,
                    notificationKey = key,
                    title = title,
                    body = body,
                    postedAtMs = postedAtMs,
                    receivedAtMs = receivedAtMs
                )
                debugLog(
                    pkg,
                    notification.category,
                    postedAtMs,
                    inserted,
                    if (inserted) "CAPTURED" else "SKIPPED_DUPLICATE"
                )
                if (inserted) {
                    val intent = Intent(ACTION_CANDIDATE_DETECTED).apply {
                        setPackage(applicationContext.packageName)
                    }
                    applicationContext.sendBroadcast(intent)
                }
            } catch (_: Throwable) {
                // Never crash the Android notification listener process.
            }
        }
    }

    companion object {
        private const val TAG = "FlatMaatesListener"
        const val ACTION_CANDIDATE_DETECTED =
            "com.flatmaates.flatmaates.CANDIDATE_DETECTED"

        private val BLOCKED_PACKAGES = setOf(
            "com.truecaller",
            "com.truecaller.debug",
            "com.google.android.dialer",
            "com.android.dialer",
            "com.android.systemui",
            "com.google.android.gm",
            "com.instagram.android",
            "com.facebook.katana",
            "com.zhiliaoapp.musically",
            "com.twitter.android",
            "com.snapchat.android"
        )

        private val FINANCIAL_APP_PACKAGES = setOf(
            "com.google.android.apps.nbu.paisa.user", // Google Pay
            "com.phonepe.app", // PhonePe
            "net.one97.paytm", // Paytm
            "in.org.npci.upiapp", // BHIM
            "in.amazon.mShop.android.shopping", // Amazon Pay
            "com.dreamplug.androidapp", // CRED
            "com.axis.mobile", // Axis Mobile
            "com.sbi.SBIFreedomPlus", // SBI YONO
            "com.sbi.lotusintouch", // YONO SBI
            "com.snapwork.hdfc", // HDFC Bank
            "com.csam.icici.bank.imobile", // ICICI iMobile
            "com.msf.kbank.mobile" // Kotak
        )

        private val SMS_PACKAGES = setOf(
            "com.google.android.apps.messaging",
            "com.samsung.android.messaging",
            "com.android.mms",
            "com.motorola.messaging"
        )

        private val ECOMMERCE_PACKAGES = setOf(
            "com.grofers.customerapp", // Blinkit
            "in.swiggy.android", // Swiggy
            "com.flipkart.android", // Flipkart
            "com.application.zomato", // Zomato
            "com.zepto.consumer" // Zepto
        )

        private val MESSAGING_PACKAGES = setOf(
            "com.whatsapp",
            "com.whatsapp.w4b"
        )

        private val TRANSACTION_VERB_REGEX = Regex(
            "(\\bdebited\\b|\\bcredited\\b|\\bpaid\\b|\\bsent\\b|\\breceived\\b|\\btransferred\\b|\\bspent\\b|\\bpayment\\s+(?:of|successful|completed)\\b|\\brefund\\s+(?:of|processed|credited)\\b|\\bA/C\\s+[Xx*\\d]+\\s+(?:debited|credited)\\b)",
            RegexOption.IGNORE_CASE
        )

        private val AMOUNT_OR_CURRENCY_REGEX = Regex(
            "(?:₹|\\bINR\\b|\\bRs\\.?\\s*\\d|(?:debited|credited|paid|sent|received|transferred|payment\\s+of|refund\\s+of)\\s+(?:by|with|of)?\\s*[0-9][0-9,]*(?:\\.[0-9]{1,2})?)",
            RegexOption.IGNORE_CASE
        )

        private val NEGATIVE_NOISE_REGEX = Regex(
            "(\\bOTP\\b|one[- ]time\\s+password|verification\\s+code|do\\s+not\\s+share|bill\\s+payment\\s+reminder|is\\s+eligible|pre[- ]?approved|payment\\s+offers?|truecaller|missed\\s+call|order\\s+(?:placed|confirmed|shipped|delivered)|out\\s+for\\s+delivery|available\\s+balance|balance\\s+is|new\\s+login|login\\s+alert|recharge\\s+now|loan\\s+(?:offer|up\\s+to))",
            RegexOption.IGNORE_CASE
        )

        fun shouldCapture(packageName: String, title: String, body: String): Boolean {
            if (packageName in BLOCKED_PACKAGES) return false

            val isFinancial = packageName in FINANCIAL_APP_PACKAGES
            val isSms = packageName in SMS_PACKAGES
            val isEcommerce = packageName in ECOMMERCE_PACKAGES
            val isMessaging = packageName in MESSAGING_PACKAGES

            // Precision over recall: ignore unknown packages.
            if (!isFinancial && !isSms && !isEcommerce && !isMessaging) {
                return false
            }

            val combined = "$title $body"
            if (NEGATIVE_NOISE_REGEX.containsMatchIn(combined)) {
                // Allow only if there is an explicit payment/refund settlement signal alongside.
                val hasExplicitPayment = Regex(
                    "(\\bdebited\\b|\\bcredited\\b|payment\\s+of\\s+.*successful|refund\\s+.*credited)",
                    RegexOption.IGNORE_CASE
                ).containsMatchIn(combined)
                if (!hasExplicitPayment) return false
            }

            val hasVerb = TRANSACTION_VERB_REGEX.containsMatchIn(combined)
            val hasAmount = AMOUNT_OR_CURRENCY_REGEX.containsMatchIn(combined)

            return if (isFinancial) {
                hasVerb && hasAmount
            } else {
                // SMS, E-commerce, and WhatsApp require both strong verb and amount/currency.
                hasVerb && hasAmount
            }
        }
    }
}
