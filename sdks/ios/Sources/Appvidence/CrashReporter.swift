import Foundation
#if canImport(UIKit)
import UIKit
#endif

final class CrashReporter {

    private let config: AppvidenceConfig
    private var previousExceptionHandler: (@convention(c) (NSException) -> Void)?
    private let crashDirectory: URL

    init(config: AppvidenceConfig) {
        self.config = config
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.crashDirectory = docs.appendingPathComponent("appvidence_crashes", isDirectory: true)
        try? FileManager.default.createDirectory(at: crashDirectory, withIntermediateDirectories: true)
    }

    func install() {
        guard config.enableCrashReporting else { return }

        sendPendingCrashes()

        previousExceptionHandler = NSGetUncaughtExceptionHandler()

        NSSetUncaughtExceptionHandler { exception in
            CrashReporter.handleException(exception)
        }

        setupSignalHandlers()
    }

    func uninstall() {
        NSSetUncaughtExceptionHandler(previousExceptionHandler)
    }

    private static func handleException(_ exception: NSException) {
        let crash = CrashData(
            timestamp: Date().timeIntervalSince1970 * 1000,
            sessionId: Appvidence.shared.sessionManager.sessionId,
            type: "exception",
            name: exception.name.rawValue,
            reason: exception.reason ?? "",
            stackTrace: exception.callStackSymbols,
            device: Appvidence.shared.deviceInfo.toDictionary(),
            appState: collectAppState()
        )

        saveCrashToDisk(crash)
    }

    private func setupSignalHandlers() {
        let signals: [Int32] = [SIGABRT, SIGBUS, SIGFPE, SIGILL, SIGSEGV, SIGTRAP]
        for sig in signals {
            signal(sig) { signalNumber in
                let crash = CrashData(
                    timestamp: Date().timeIntervalSince1970 * 1000,
                    sessionId: Appvidence.shared.sessionManager.sessionId,
                    type: "signal",
                    name: "Signal \(signalNumber)",
                    reason: CrashReporter.signalName(signalNumber),
                    stackTrace: Thread.callStackSymbols,
                    device: Appvidence.shared.deviceInfo.toDictionary(),
                    appState: CrashReporter.collectAppState()
                )
                CrashReporter.saveCrashToDisk(crash)
                exit(signalNumber)
            }
        }
    }

    private static func signalName(_ signal: Int32) -> String {
        switch signal {
        case SIGABRT: return "SIGABRT"
        case SIGBUS: return "SIGBUS"
        case SIGFPE: return "SIGFPE"
        case SIGILL: return "SIGILL"
        case SIGSEGV: return "SIGSEGV"
        case SIGTRAP: return "SIGTRAP"
        default: return "UNKNOWN(\(signal))"
        }
    }

    private static func saveCrashToDisk(_ crash: CrashData) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("appvidence_crashes", isDirectory: true)
        let file = dir.appendingPathComponent("crash_\(Int(crash.timestamp)).json")
        if let data = try? JSONSerialization.data(withJSONObject: crash.toDictionary()) {
            try? data.write(to: file)
        }
    }

    private func sendPendingCrashes() {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: crashDirectory,
            includingPropertiesForKeys: nil
        ) else { return }

        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let json = String(data: data, encoding: .utf8) {
                Appvidence.shared.eventTracker?.trackRaw(event: "crash_report", rawJson: json)
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    private static func collectAppState() -> [String: Any] {
        var state: [String: Any] = [
            "memory_used": ProcessInfo.processInfo.physicalMemory,
            "processor_count": ProcessInfo.processInfo.processorCount,
        ]
        #if canImport(UIKit)
        DispatchQueue.main.sync {
            state["battery_level"] = UIDevice.current.batteryLevel
            state["battery_state"] = UIDevice.current.batteryState.rawValue
        }
        #endif
        return state
    }
}

struct CrashData {
    let timestamp: Double
    let sessionId: String
    let type: String
    let name: String
    let reason: String
    let stackTrace: [String]
    let device: [String: Any]
    let appState: [String: Any]

    func toDictionary() -> [String: Any] {
        return [
            "timestamp": timestamp,
            "session_id": sessionId,
            "type": type,
            "name": name,
            "reason": reason,
            "stack_trace": stackTrace,
            "device": device,
            "app_state": appState,
        ]
    }
}
