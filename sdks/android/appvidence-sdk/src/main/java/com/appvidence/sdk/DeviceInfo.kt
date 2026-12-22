package com.appvidence.sdk

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

internal class DeviceInfo(private val context: Context) {

    val manufacturer: String = Build.MANUFACTURER
    val model: String = Build.MODEL
    val osVersion: String = Build.VERSION.RELEASE
    val sdkInt: Int = Build.VERSION.SDK_INT
    val brand: String = Build.BRAND
    val device: String = Build.DEVICE

    val appVersion: String by lazy {
        try {
            val info = context.packageManager.getPackageInfo(context.packageName, 0)
            info.versionName ?: "unknown"
        } catch (_: PackageManager.NameNotFoundException) {
            "unknown"
        }
    }

    val appBuild: Long by lazy {
        try {
            val info = context.packageManager.getPackageInfo(context.packageName, 0)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                info.versionCode.toLong()
            }
        } catch (_: PackageManager.NameNotFoundException) {
            0L
        }
    }

    val packageName: String = context.packageName

    fun toMap(): Map<String, Any?> = mapOf(
        "platform" to "android",
        "manufacturer" to manufacturer,
        "model" to model,
        "brand" to brand,
        "device" to device,
        "os_version" to osVersion,
        "sdk_int" to sdkInt,
        "app_version" to appVersion,
        "app_build" to appBuild,
        "package_name" to packageName,
    )
}
