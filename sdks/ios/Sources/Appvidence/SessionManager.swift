import Foundation

final class SessionManager {

    private(set) var sessionId: String = ""
    var userId: String?
    var userProperties: [String: Any] = [:]

    private let defaults = UserDefaults.standard
    private let sessionIdKey = "appvidence_session_id"
    private let sessionStartKey = "appvidence_session_start"

    func startSession() {
        sessionId = UUID().uuidString
        defaults.set(sessionId, forKey: sessionIdKey)
        defaults.set(Date().timeIntervalSince1970, forKey: sessionStartKey)
    }

    func endSession() {
        let start = defaults.double(forKey: sessionStartKey)
        let durationMs = (Date().timeIntervalSince1970 - start) * 1000

        Appvidence.track("session_end", properties: [
            "duration_ms": Int(durationMs),
            "user_id": userId as Any,
        ])
    }

    func toDictionary() -> [String: Any] {
        return [
            "session_id": sessionId,
            "user_id": userId as Any,
            "user_properties": userProperties,
        ]
    }
}
