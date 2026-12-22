package com.appvidence.sdk

import android.content.Context
import kotlinx.coroutines.*
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ConcurrentLinkedQueue

internal class EventTracker(
    private val context: Context,
    private val config: AppvidenceConfig,
) {

    private val eventQueue = ConcurrentLinkedQueue<String>()
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var flushJob: Job? = null
    private val eventsDir = File(context.filesDir, "appvidence_events")

    fun start() {
        eventsDir.mkdirs()
        loadPersistedEvents()
        flushJob = scope.launch {
            while (isActive) {
                delay(config.flushIntervalMs)
                flush()
            }
        }
    }

    fun stop() {
        flushJob?.cancel()
        persistEvents()
        scope.cancel()
    }

    fun track(event: String, properties: Map<String, Any?>) {
        val json = buildEventJson(event, properties)
        enqueue(json)
    }

    fun trackRaw(event: String, rawJson: String) {
        val json = """{"event":"$event","data":$rawJson,"_project_id":"${config.projectId}"}"""
        enqueue(json)
    }

    fun flush() {
        if (eventQueue.isEmpty()) return

        val batch = mutableListOf<String>()
        while (batch.size < config.maxBatchSize) {
            val item = eventQueue.poll() ?: break
            batch.add(item)
        }

        if (batch.isEmpty()) return

        try {
            sendBatch(batch)
        } catch (e: Exception) {
            if (config.debug) {
                android.util.Log.w("Appvidence", "Flush failed, re-queuing ${batch.size} events", e)
            }
            batch.forEach { eventQueue.offer(it) }
        }
    }

    private fun enqueue(json: String) {
        if (eventQueue.size >= config.maxStoredEvents) {
            eventQueue.poll()
        }
        eventQueue.offer(json)
    }

    private fun buildEventJson(event: String, properties: Map<String, Any?>): String {
        val sb = StringBuilder()
        sb.append("{")
        sb.append("\"event\":\"$event\",")
        sb.append("\"project_id\":\"${config.projectId}\",")
        sb.append("\"properties\":{")
        val entries = properties.entries.toList()
        entries.forEachIndexed { i, (k, v) ->
            sb.append("\"$k\":${jsonValue(v)}")
            if (i < entries.size - 1) sb.append(",")
        }
        sb.append("}}")
        return sb.toString()
    }

    private fun sendBatch(batch: List<String>) {
        val payload = """{"api_key":"${config.apiKey}","batch":[${batch.joinToString(",")}]}"""
        val url = URL("${config.endpoint}/events")
        val conn = url.openConnection() as HttpURLConnection
        try {
            conn.requestMethod = "POST"
            conn.setRequestProperty("Content-Type", "application/json")
            conn.setRequestProperty("X-API-Key", config.apiKey)
            conn.doOutput = true
            conn.connectTimeout = 10_000
            conn.readTimeout = 10_000
            conn.outputStream.use { it.write(payload.toByteArray()) }

            val code = conn.responseCode
            if (code !in 200..299) {
                throw RuntimeException("Server returned $code")
            }
        } finally {
            conn.disconnect()
        }
    }

    private fun persistEvents() {
        val file = File(eventsDir, "pending.json")
        val items = mutableListOf<String>()
        while (true) {
            val item = eventQueue.poll() ?: break
            items.add(item)
        }
        if (items.isNotEmpty()) {
            file.writeText("[${items.joinToString(",")}]")
        }
    }

    private fun loadPersistedEvents() {
        val file = File(eventsDir, "pending.json")
        if (!file.exists()) return
        try {
            val text = file.readText()
            val trimmed = text.trim().removePrefix("[").removeSuffix("]")
            if (trimmed.isNotBlank()) {
                // Simple split on top-level commas between JSON objects
                var depth = 0
                val current = StringBuilder()
                for (c in trimmed) {
                    when (c) {
                        '{' -> { depth++; current.append(c) }
                        '}' -> { depth--; current.append(c); if (depth == 0) { eventQueue.offer(current.toString()); current.clear() } }
                        ',' -> { if (depth == 0) { /* skip delimiter */ } else current.append(c) }
                        else -> current.append(c)
                    }
                }
            }
            file.delete()
        } catch (_: Exception) {
            file.delete()
        }
    }

    private fun jsonValue(value: Any?): String = when (value) {
        null -> "null"
        is Number -> value.toString()
        is Boolean -> value.toString()
        is Map<*, *> -> {
            val entries = value.entries.toList()
            val sb = StringBuilder("{")
            entries.forEachIndexed { i, (k, v) ->
                sb.append("\"$k\":${jsonValue(v)}")
                if (i < entries.size - 1) sb.append(",")
            }
            sb.append("}")
            sb.toString()
        }
        is Collection<*> -> "[${value.joinToString(",") { jsonValue(it) }}]"
        else -> "\"${value.toString().replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")}\""
    }
}
