import Foundation

public struct AppvidenceConfig {
    public let apiKey: String
    public let projectId: String
    public var endpoint: String
    public var enableCrashReporting: Bool
    public var enableNetworkMonitoring: Bool
    public var flushIntervalSeconds: TimeInterval
    public var maxBatchSize: Int
    public var maxStoredEvents: Int
    public var debug: Bool

    public init(
        apiKey: String,
        projectId: String,
        endpoint: String = "https://api.appvidence.com/v1/ingest",
        enableCrashReporting: Bool = true,
        enableNetworkMonitoring: Bool = true,
        flushIntervalSeconds: TimeInterval = 30,
        maxBatchSize: Int = 50,
        maxStoredEvents: Int = 1000,
        debug: Bool = false
    ) {
        self.apiKey = apiKey
        self.projectId = projectId
        self.endpoint = endpoint
        self.enableCrashReporting = enableCrashReporting
        self.enableNetworkMonitoring = enableNetworkMonitoring
        self.flushIntervalSeconds = flushIntervalSeconds
        self.maxBatchSize = maxBatchSize
        self.maxStoredEvents = maxStoredEvents
        self.debug = debug
    }
}
