package com.appvidence.sdk

import android.app.Application
import android.content.Context

object Appvidence {

    private var config: AppvidenceConfig? = null
    private lateinit var appContext: Context

    internal val crashReporter by lazy { CrashReporter(appContext, config!!) }
    internal val eventTracker by lazy { EventTracker(appContext, config!!) }
    internal val networkMonitor by lazy { NetworkMonitor(config!!) }
    internal val sessionManager by lazy { SessionManager(appContext) }
    internal val deviceInfo by lazy { DeviceInfo(appContext) }

    @JvmStatic
    fun init(application: Application, config: AppvidenceConfig) {
        this.appContext = application.applicationContext
        this.config = config

        sessionManager.startSession()
        crashReporter.install()
        eventTracker.start()

        if (config.enableNetworkMonitoring) {
            networkMonitor.start()
        }

        track("sdk_initialized", mapOf(
            "sdk_version" to BuildConfig.SDK_VERSION,
            "device" to deviceInfo.toMap()
        ))
    }

    @JvmStatic
    fun track(event: String, properties: Map<String, Any?> = emptyMap()) {
        val enriched = properties.toMutableMap().apply {
            put("_session_id", sessionManager.sessionId)
            put("_timestamp", System.currentTimeMillis())
        }
        eventTracker.track(event, enriched)
    }

    @JvmStatic
    fun setUserId(userId: String) {
        sessionManager.userId = userId
    }

    @JvmStatic
    fun setUserProperties(properties: Map<String, Any?>) {
        sessionManager.userProperties = properties
    }

    @JvmStatic
    fun startScreen(screenName: String) {
        track("screen_view", mapOf("screen_name" to screenName))
    }

    @JvmStatic
    fun flush() {
        eventTracker.flush()
    }

    @JvmStatic
    fun shutdown() {
        eventTracker.stop()
        crashReporter.uninstall()
        sessionManager.endSession()
    }
}
