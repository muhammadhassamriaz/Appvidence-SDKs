import Foundation
#if canImport(UIKit)
import UIKit
#endif

public final class Appvidence {

    public static let shared = Appvidence()

    private(set) var config: AppvidenceConfig?
    private(set) var sessionManager = SessionManager()
    private(set) var deviceInfo = DeviceInfo()
    private(set) var eventTracker: EventTracker?
    private(set) var crashReporter: CrashReporter?
    private(set) var networkMonitor: NetworkMonitor?

    private init() {}

    public static func initialize(config: AppvidenceConfig) {
        shared.config = config
        shared.eventTracker = EventTracker(config: config)
        shared.crashReporter = CrashReporter(config: config)
        shared.networkMonitor = NetworkMonitor(config: config)

        shared.sessionManager.startSession()
        shared.crashReporter?.install()
        shared.eventTracker?.start()

        if config.enableNetworkMonitoring {
            shared.networkMonitor?.start()
        }

        track("sdk_initialized", properties: [
            "sdk_version": SDKConstants.version,
            "device": shared.deviceInfo.toDictionary(),
        ])

        setupLifecycleObservers()
    }

    public static func track(_ event: String, properties: [String: Any] = [:]) {
        var enriched = properties
        enriched["_session_id"] = shared.sessionManager.sessionId
        enriched["_timestamp"] = Date().timeIntervalSince1970 * 1000
        shared.eventTracker?.track(event: event, properties: enriched)
    }

    public static func setUserId(_ userId: String) {
        shared.sessionManager.userId = userId
    }

    public static func setUserProperties(_ properties: [String: Any]) {
        shared.sessionManager.userProperties = properties
    }

    public static func startScreen(_ screenName: String) {
        track("screen_view", properties: ["screen_name": screenName])
    }

    public static func flush() {
        shared.eventTracker?.flush()
    }

    public static func shutdown() {
        shared.eventTracker?.stop()
        shared.crashReporter?.uninstall()
        shared.sessionManager.endSession()
    }

    private static func setupLifecycleObservers() {
        #if canImport(UIKit)
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil, queue: .main
        ) { _ in
            shared.eventTracker?.flush()
            track("app_background")
        }

        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil, queue: .main
        ) { _ in
            track("app_foreground")
        }

        NotificationCenter.default.addObserver(
            forName: UIApplication.willTerminateNotification,
            object: nil, queue: .main
        ) { _ in
            shared.eventTracker?.flush()
            shutdown()
        }
        #endif
    }
}

enum SDKConstants {
    static let version = "0.1.0"
}
