package com.appvidence.sdk

data class AppvidenceConfig(
    val apiKey: String,
    val projectId: String,
    val endpoint: String = "https://api.appvidence.com/v1/ingest",
    val enableCrashReporting: Boolean = true,
    val enableNetworkMonitoring: Boolean = true,
    val flushIntervalMs: Long = 30_000L,
    val maxBatchSize: Int = 50,
    val maxStoredEvents: Int = 1000,
    val debug: Boolean = false,
) {
    class Builder(private val apiKey: String, private val projectId: String) {
        private var endpoint = "https://api.appvidence.com/v1/ingest"
        private var enableCrashReporting = true
        private var enableNetworkMonitoring = true
        private var flushIntervalMs = 30_000L
        private var maxBatchSize = 50
        private var maxStoredEvents = 1000
        private var debug = false

        fun endpoint(url: String) = apply { endpoint = url }
        fun enableCrashReporting(enable: Boolean) = apply { enableCrashReporting = enable }
        fun enableNetworkMonitoring(enable: Boolean) = apply { enableNetworkMonitoring = enable }
        fun flushInterval(ms: Long) = apply { flushIntervalMs = ms }
        fun maxBatchSize(size: Int) = apply { maxBatchSize = size }
        fun maxStoredEvents(max: Int) = apply { maxStoredEvents = max }
        fun debug(enable: Boolean) = apply { debug = enable }

        fun build() = AppvidenceConfig(
            apiKey = apiKey,
            projectId = projectId,
            endpoint = endpoint,
            enableCrashReporting = enableCrashReporting,
            enableNetworkMonitoring = enableNetworkMonitoring,
            flushIntervalMs = flushIntervalMs,
            maxBatchSize = maxBatchSize,
            maxStoredEvents = maxStoredEvents,
            debug = debug,
        )
    }
}
