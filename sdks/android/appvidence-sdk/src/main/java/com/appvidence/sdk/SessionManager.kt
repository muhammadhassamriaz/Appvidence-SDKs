package com.appvidence.sdk

import android.content.Context
import java.util.UUID

internal class SessionManager(private val context: Context) {

    var sessionId: String = ""
        private set

    var userId: String? = null
    var userProperties: Map<String, Any?> = emptyMap()

    private val prefs by lazy {
        context.getSharedPreferences("appvidence_session", Context.MODE_PRIVATE)
    }

    fun startSession() {
        sessionId = UUID.randomUUID().toString()
        prefs.edit()
            .putString("session_id", sessionId)
            .putLong("session_start", System.currentTimeMillis())
            .apply()
    }

    fun endSession() {
        val start = prefs.getLong("session_start", System.currentTimeMillis())
        val durationMs = System.currentTimeMillis() - start

        Appvidence.track("session_end", mapOf(
            "duration_ms" to durationMs,
            "user_id" to userId,
        ))
    }

    fun toMap(): Map<String, Any?> = mapOf(
        "session_id" to sessionId,
        "user_id" to userId,
        "user_properties" to userProperties,
    )
}
