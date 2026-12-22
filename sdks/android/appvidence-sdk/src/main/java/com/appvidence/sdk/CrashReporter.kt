package com.appvidence.sdk

import android.content.Context
import java.io.File
import java.io.PrintWriter
import java.io.StringWriter

internal class CrashReporter(
    private val context: Context,
    private val config: AppvidenceConfig,
) {

    private var previousHandler: Thread.UncaughtExceptionHandler? = null
    private val crashDir = File(context.filesDir, "appvidence_crashes")

    fun install() {
        if (!config.enableCrashReporting) return

        crashDir.mkdirs()
        sendPendingCrashes()

        previousHandler = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            handleCrash(thread, throwable)
            previousHandler?.uncaughtException(thread, throwable)
        }
    }

    fun uninstall() {
        Thread.setDefaultUncaughtExceptionHandler(previousHandler)
    }

    private fun handleCrash(thread: Thread, throwable: Throwable) {
        val crash = CrashReport(
            timestamp = System.currentTimeMillis(),
            sessionId = Appvidence.sessionManager.sessionId,
            threadName = thread.name,
            exceptionClass = throwable.javaClass.name,
            message = throwable.message ?: "",
            stackTrace = throwable.stackTraceString(),
            causedBy = throwable.cause?.let {
                CrashReport.CausedBy(
                    exceptionClass = it.javaClass.name,
                    message = it.message ?: "",
                    stackTrace = it.stackTraceString(),
                )
            },
            device = Appvidence.deviceInfo.toMap(),
            appState = collectAppState(),
        )

        saveCrashToDisk(crash)
    }

    private fun saveCrashToDisk(crash: CrashReport) {
        val file = File(crashDir, "crash_${crash.timestamp}.json")
        file.writeText(crash.toJson())
    }

    private fun sendPendingCrashes() {
        val files = crashDir.listFiles() ?: return
        for (file in files) {
            try {
                val json = file.readText()
                Appvidence.eventTracker.trackRaw("crash_report", json)
                file.delete()
            } catch (_: Exception) {
                // best-effort
            }
        }
    }

    private fun collectAppState(): Map<String, Any?> {
        val runtime = Runtime.getRuntime()
        return mapOf(
            "free_memory" to runtime.freeMemory(),
            "total_memory" to runtime.totalMemory(),
            "max_memory" to runtime.maxMemory(),
        )
    }

    private fun Throwable.stackTraceString(): String {
        val sw = StringWriter()
        printStackTrace(PrintWriter(sw))
        return sw.toString()
    }
}

internal data class CrashReport(
    val timestamp: Long,
    val sessionId: String,
    val threadName: String,
    val exceptionClass: String,
    val message: String,
    val stackTrace: String,
    val causedBy: CausedBy?,
    val device: Map<String, Any?>,
    val appState: Map<String, Any?>,
) {
    data class CausedBy(
        val exceptionClass: String,
        val message: String,
        val stackTrace: String,
    )

    fun toJson(): String {
        val sb = StringBuilder()
        sb.append("{")
        sb.appendField("timestamp", timestamp)
        sb.appendField("session_id", sessionId)
        sb.appendField("thread", threadName)
        sb.appendField("exception", exceptionClass)
        sb.appendField("message", message)
        sb.appendField("stack_trace", stackTrace)
        if (causedBy != null) {
            sb.append("\"caused_by\":{")
            sb.appendField("exception", causedBy.exceptionClass)
            sb.appendField("message", causedBy.message)
            sb.appendField("stack_trace", causedBy.stackTrace, last = true)
            sb.append("},")
        }
        sb.appendMap("device", device)
        sb.appendMap("app_state", appState, last = true)
        sb.append("}")
        return sb.toString()
    }

    private fun StringBuilder.appendField(key: String, value: Any?, last: Boolean = false) {
        append("\"$key\":${jsonValue(value)}")
        if (!last) append(",")
    }

    private fun StringBuilder.appendMap(key: String, map: Map<String, Any?>, last: Boolean = false) {
        append("\"$key\":{")
        val entries = map.entries.toList()
        entries.forEachIndexed { i, (k, v) ->
            append("\"$k\":${jsonValue(v)}")
            if (i < entries.size - 1) append(",")
        }
        append("}")
        if (!last) append(",")
    }

    private fun jsonValue(value: Any?): String = when (value) {
        null -> "null"
        is Number -> value.toString()
        is Boolean -> value.toString()
        else -> "\"${value.toString().replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")}\""
    }
}
