# Appvidence iOS SDK

Lightweight analytics, crash reporting, and network monitoring SDK for iOS and macOS apps.

## Installation

### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/muhammadhassamriaz/Appvidence-SDKs.git", from: "0.1.0")
]
```

Or in Xcode: File > Add Package Dependencies > enter `https://github.com/muhammadhassamriaz/Appvidence-SDKs`.

### Local Development

Drag the `sdks/ios` folder into your Xcode project as a local package.

## Quick Start

Initialize in your `AppDelegate` or `App` struct:

```swift
import Appvidence

// In AppDelegate
func application(_ application: UIApplication,
                 didFinishLaunchingWithOptions launchOptions: ...) -> Bool {

    let config = AppvidenceConfig(
        apiKey: "your-api-key",
        projectId: "your-project-id",
        endpoint: "https://your-api.com/v1/ingest",
        debug: true
    )

    Appvidence.initialize(config: config)
    return true
}

// Or in SwiftUI App
@main
struct MyApp: App {
    init() {
        let config = AppvidenceConfig(
            apiKey: "your-api-key",
            projectId: "your-project-id"
        )
        Appvidence.initialize(config: config)
    }
}
```

## Event Tracking

```swift
// Track custom events
Appvidence.track("button_clicked", properties: [
    "button_name": "checkout",
    "screen": "cart"
])

// Track screen views
Appvidence.startScreen("HomeScreen")

// Set user identity
Appvidence.setUserId("user-123")
Appvidence.setUserProperties([
    "plan": "premium",
    "company": "Acme Inc"
])
```

## Crash Reporting

Crashes (uncaught exceptions and fatal signals) are captured automatically. Reports are stored locally and sent on the next app launch.

Captured signals: `SIGABRT`, `SIGBUS`, `SIGFPE`, `SIGILL`, `SIGSEGV`, `SIGTRAP`

## Network Monitoring

### Automatic (URLProtocol)

Enabled by default when `enableNetworkMonitoring` is true. Intercepts all `URLSession` requests automatically.

### Manual tracking

```swift
Appvidence.trackNetworkRequest(
    url: "https://api.example.com/users",
    method: "GET",
    statusCode: 200,
    responseSize: 1024,
    durationMs: 150
)
```

## App Lifecycle

The SDK automatically tracks:
- `app_background` — when the app enters background
- `app_foreground` — when the app returns to foreground
- `session_end` — on app termination

## Configuration

| Option | Default | Description |
|--------|---------|-------------|
| `apiKey` | required | Your Appvidence API key |
| `projectId` | required | Your project ID |
| `endpoint` | `https://api.appvidence.com/v1/ingest` | API endpoint URL |
| `enableCrashReporting` | `true` | Auto-capture crashes |
| `enableNetworkMonitoring` | `true` | Intercept network requests |
| `flushIntervalSeconds` | `30` | Event batch flush interval |
| `maxBatchSize` | `50` | Max events per batch |
| `maxStoredEvents` | `1000` | Max events stored locally |
| `debug` | `false` | Print debug logs |

## Flushing & Shutdown

```swift
// Force flush events
Appvidence.flush()

// Clean shutdown
Appvidence.shutdown()
```

## Requirements

- iOS 14.0+ / macOS 12.0+
- Swift 5.9+
- Xcode 15+

SDK releases use semantic version tags such as `0.1.0`. The repository root package manifest exposes the `Appvidence` product for Swift Package Manager.

## License

MIT
