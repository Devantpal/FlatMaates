package com.flatmaates.flatmaates

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import java.security.MessageDigest
import java.util.UUID

/**
 * Local-only SQLite buffer for detected Android notification candidates.
 * Stores bounded metadata on-device even when the Flutter process is terminated.
 * Raw notification content is NEVER uploaded to any remote service.
 */
class NotificationCandidateStore(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DB_NAME, null, DB_VERSION) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_NAME (
                id TEXT PRIMARY KEY,
                package_name TEXT NOT NULL,
                notification_key TEXT NOT NULL,
                title TEXT NOT NULL,
                body TEXT NOT NULL,
                dedup_hash TEXT NOT NULL UNIQUE,
                posted_at_ms INTEGER NOT NULL,
                received_at_ms INTEGER NOT NULL
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Local buffer only; preserve schema forward-compatibly.
    }

    fun insertCandidate(
        packageName: String,
        notificationKey: String,
        title: String,
        body: String,
        postedAtMs: Long,
        receivedAtMs: Long
    ): Boolean {
        val safePackage = sanitize(packageName, MAX_PACKAGE_LEN)
        if (safePackage.isEmpty()) return false
        val safeKey = sanitize(notificationKey, MAX_KEY_LEN)
        // Compute deterministic deduplication hash BEFORE truncating title/body.
        val dedupHash = computeDedupHash(safePackage, safeKey, postedAtMs)
        val safeTitle = sanitize(title, MAX_TITLE_LEN)
        val safeBody = sanitize(body, MAX_BODY_LEN)

        val values = ContentValues().apply {
            put("id", UUID.randomUUID().toString())
            put("package_name", safePackage)
            put("notification_key", safeKey)
            put("title", safeTitle)
            put("body", safeBody)
            put("dedup_hash", dedupHash)
            put("posted_at_ms", postedAtMs)
            put("received_at_ms", receivedAtMs)
        }

        val rowId = writableDatabase.insertWithOnConflict(
            TABLE_NAME,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
        return rowId != -1L
    }

    fun drainPendingCandidates(limit: Int = 100): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        val ids = mutableListOf<String>()
        val db = writableDatabase
        db.beginTransaction()
        try {
            db.query(
                TABLE_NAME,
                arrayOf(
                    "id",
                    "package_name",
                    "notification_key",
                    "title",
                    "body",
                    "dedup_hash",
                    "posted_at_ms",
                    "received_at_ms"
                ),
                null,
                null,
                null,
                null,
                "received_at_ms DESC",
                limit.toString()
            ).use { cursor ->
                while (cursor.moveToNext()) {
                    val id = cursor.getString(0)
                    ids.add(id)
                    list.add(
                        mapOf(
                            "id" to id,
                            "packageName" to cursor.getString(1),
                            "notificationKey" to cursor.getString(2),
                            "title" to cursor.getString(3),
                            "text" to cursor.getString(4),
                            "dedupHash" to cursor.getString(5),
                            "postedAtMs" to cursor.getLong(6),
                            "receivedAtMs" to cursor.getLong(7)
                        )
                    )
                }
            }
            if (ids.isNotEmpty()) {
                val placeholders = ids.joinToString(",") { "?" }
                db.delete(TABLE_NAME, "id IN ($placeholders)", ids.toTypedArray())
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        return list
    }

    companion object {
        private const val DB_NAME = "flatmaates_detection_buffer.db"
        private const val DB_VERSION = 1
        private const val TABLE_NAME = "pending_candidates"
        private const val PREFS_NAME = "flatmaates_detection_prefs"
        private const val KEY_ENABLED = "detection_enabled"

        const val MAX_PACKAGE_LEN = 160
        const val MAX_KEY_LEN = 256
        const val MAX_TITLE_LEN = 240
        const val MAX_BODY_LEN = 600

        fun isDetectionEnabled(context: Context): Boolean {
            val prefs = context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getBoolean(KEY_ENABLED, true)
        }

        fun setDetectionEnabled(context: Context, enabled: Boolean) {
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ENABLED, enabled)
                .apply()
        }

        fun computeDedupHash(
            packageName: String,
            notificationKey: String,
            postedAtMs: Long
        ): String {
            val input = "$packageName|$notificationKey|$postedAtMs"
            val digest = MessageDigest.getInstance("SHA-256")
                .digest(input.toByteArray(Charsets.UTF_8))
            return digest.joinToString("") { "%02x".format(it) }
        }

        fun sanitize(raw: String?, maxLen: Int): String {
            if (raw == null) return ""
            val cleaned = raw.replace(Regex("[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F]"), " ")
                .trim()
            return if (cleaned.length <= maxLen) cleaned else cleaned.substring(0, maxLen)
        }
    }
}
