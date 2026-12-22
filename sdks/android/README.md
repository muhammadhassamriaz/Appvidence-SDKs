# Appvidence Android SDK

Lightweight analytics, crash reporting, and network monitoring SDK for Android apps.

## Installation

The Android SDK is published as source in [Appvidence-SDKs](https://github.com/muhammadhassamriaz/Appvidence-SDKs). Check out the repository (or download an SDK release archive), then include `sdks/android` as a Gradle project. In the host app's `settings.gradle.kts`:

```kotlin
include(":appvidence-android-sdk")
project(":appvidence-android-sdk").projectDir = file("../Appvidence-SDKs/sdks/android")
```

In the app module's `build.gradle.kts`:

```kotlin
dependencies {
    implementation(project(":appvidence-android-sdk"))
}
```

The SDK targets Android API 21+ and Java 11 bytecode. It uses Kotlin 2.0.21 and Android Gradle Plugin 8.7.3 to build; apps should use compatible Gradle, Kotlin, and Android Gradle Plugin versions. SDK releases are published from semantic version Git tags (for example, `0.1.0`) on GitHub.

## Quick Start

Initialize in your `Application` class:

```kotlin
class MyApp : Application() {
    override fun onCreate() {
        super.onCreate()

        val config = AppvidenceConfig.Builder(
            apiKey = "your-api-key",
            projectId = "your-project-id"
        )
            .endpoint("https://your-api.com/v1/ingest")
            .debug(true)
            .build()

        Appvidence.init(this, config)
    }
}
```

## Event Tracking

```kotlin
// Track custom events
Appvidence.track("button_clicked", mapOf(
    "button_name" to "checkout",
    "screen" to "cart"
))

// Track screen views
Appvidence.startScreen("HomeScreen")

// Set user identity
Appvidence.setUserId("user-123")
Appvidence.setUserProperties(mapOf(
    "plan" to "premium",
    "company" to "Acme Inc"
))
```

## Crash Reporting

Crashes are captured automatically when `enableCrashReporting` is true (default). Crash reports are stored locally and sent on the next app launch.

## Network Monitoring

### Manual tracking

```kotlin
Appvidence.networkMonitor.trackRequest(
    url = "https://api.example.com/users",
    method = "GET",
    statusCode = 200,
    responseSizeBytes = 1024,
    durationMs = 150
)
```

### OkHttp Interceptor

```kotlin
val interceptor = AppvidenceInterceptor.createOkHttpInterceptor()
val client = OkHttpClient.Builder()
    .addInterceptor(interceptor as okhttp3.Interceptor)
    .build()
```

## Configuration

| Option | Default | Description |
|--------|---------|-------------|
| `apiKey` | required | Your Appvidence API key |
| `projectId` | required | Your project ID |
| `endpoint` | `https://api.appvidence.com/v1/ingest` | API endpoint URL |
| `enableCrashReporting` | `true` | Auto-capture uncaught exceptions |
| `enableNetworkMonitoring` | `true` | Enable network request tracking |
| `flushIntervalMs` | `30000` | Event batch flush interval (ms) |
| `maxBatchSize` | `50` | Max events per batch |
| `maxStoredEvents` | `1000` | Max events stored locally |
| `debug` | `false` | Enable debug logging |

## Flushing & Shutdown

```kotlin
// Force flush events
Appvidence.flush()

// Clean shutdown
Appvidence.shutdown()
```

## License

MIT
