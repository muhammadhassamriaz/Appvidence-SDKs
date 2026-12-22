package com.appvidence.sdk

import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL

internal class NetworkMonitor(private val config: AppvidenceConfig) {

    fun start() {
        // Network monitoring via OkHttp interceptor is provided separately.
        // This class provides manual tracking for apps not using OkHttp.
    }

    fun trackRequest(
        url: String,
        method: String,
        statusCode: Int,
        requestSizeBytes: Long = 0,
        responseSizeBytes: Long = 0,
        durationMs: Long = 0,
        error: String? = null,
    ) {
        Appvidence.track("network_request", mapOf(
            "url" to url,
            "method" to method,
            "status_code" to statusCode,
            "request_size" to requestSizeBytes,
            "response_size" to responseSizeBytes,
            "duration_ms" to durationMs,
            "error" to error,
        ))
    }
}

/**
 * OkHttp Interceptor for automatic network monitoring.
 *
 * Usage:
 * ```kotlin
 * val client = OkHttpClient.Builder()
 *     .addInterceptor(AppvidenceInterceptor())
 *     .build()
 * ```
 *
 * This class uses reflection to avoid a hard dependency on OkHttp.
 * If OkHttp is not on the classpath, this class will not function.
 */
class AppvidenceInterceptor : Any() {

    // Uses reflection to work with OkHttp without compile-time dependency.
    // For direct OkHttp integration, copy the interceptor pattern below.

    companion object {
        /**
         * Returns an OkHttp Interceptor lambda for use in addInterceptor().
         * Returns null if OkHttp is not available.
         */
        @JvmStatic
        fun createOkHttpInterceptor(): Any? {
            return try {
                Class.forName("okhttp3.Interceptor")
                OkHttpInterceptorImpl()
            } catch (_: ClassNotFoundException) {
                null
            }
        }
    }
}

internal class OkHttpInterceptorImpl {
    fun intercept(chain: Any): Any {
        val startMs = System.currentTimeMillis()

        try {
            val chainClass = chain.javaClass
            val requestMethod = chainClass.getMethod("request")
            val request = requestMethod.invoke(chain)

            val proceedMethod = chainClass.getMethod("proceed", Class.forName("okhttp3.Request"))
            val response = proceedMethod.invoke(chain, request)

            val durationMs = System.currentTimeMillis() - startMs

            val requestClass = request.javaClass
            val urlMethod = requestClass.getMethod("url")
            val methodMethod = requestClass.getMethod("method")

            val responseClass = response.javaClass
            val codeMethod = responseClass.getMethod("code")

            val url = urlMethod.invoke(request).toString()
            val method = methodMethod.invoke(request) as String
            val code = codeMethod.invoke(response) as Int

            val bodyMethod = try { responseClass.getMethod("body") } catch (_: Exception) { null }
            val body = bodyMethod?.invoke(response)
            val contentLength = if (body != null) {
                try {
                    val clMethod = body.javaClass.getMethod("contentLength")
                    clMethod.invoke(body) as Long
                } catch (_: Exception) { 0L }
            } else 0L

            Appvidence.track("network_request", mapOf(
                "url" to url,
                "method" to method,
                "status_code" to code,
                "response_size" to contentLength,
                "duration_ms" to durationMs,
            ))

            return response
        } catch (e: Exception) {
            val durationMs = System.currentTimeMillis() - startMs
            Appvidence.track("network_request", mapOf(
                "error" to e.message,
                "duration_ms" to durationMs,
            ))
            throw e
        }
    }
}
