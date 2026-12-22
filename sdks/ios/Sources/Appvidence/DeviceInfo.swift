import Foundation
#if canImport(UIKit)
import UIKit
#endif

final class DeviceInfo {

    var platform: String {
        #if os(iOS)
        return "ios"
        #elseif os(macOS)
        return "macos"
        #else
        return "unknown"
        #endif
    }

    var model: String {
        var size = 0
        sysctlbyname("hw.machine", nil, &size, nil, 0)
        var machine = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.machine", &machine, &size, nil, 0)
        return String(cString: machine)
    }

    var osVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
    }

    var appBuild: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "unknown"
    }

    var bundleId: String {
        Bundle.main.bundleIdentifier ?? "unknown"
    }

    var deviceName: String {
        #if canImport(UIKit)
        return UIDevice.current.name
        #else
        return Host.current().localizedName ?? "unknown"
        #endif
    }

    var systemName: String {
        #if canImport(UIKit)
        return UIDevice.current.systemName
        #else
        return "macOS"
        #endif
    }

    func toDictionary() -> [String: Any] {
        return [
            "platform": platform,
            "model": model,
            "os_version": osVersion,
            "system_name": systemName,
            "device_name": deviceName,
            "app_version": appVersion,
            "app_build": appBuild,
            "bundle_id": bundleId,
        ]
    }
}
