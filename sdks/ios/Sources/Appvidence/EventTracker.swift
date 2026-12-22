import Foundation

final class EventTracker {

    private let config: AppvidenceConfig
    private let queue = DispatchQueue(label: "com.appvidence.events", qos: .utility)
    private var events: [String] = []
    private var flushTimer: Timer?
    private let eventsFileURL: URL

    init(config: AppvidenceConfig) {
        self.config = config
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("appvidence_events", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.eventsFileURL = dir.appendingPathComponent("pending.json")
    }

    func start() {
        loadPersistedEvents()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.flushTimer = Timer.scheduledTimer(
                withTimeInterval: self.config.flushIntervalSeconds,
                repeats: true
            ) { [weak self] _ in
                self?.flush()
            }
        }
    }

    func stop() {
        flushTimer?.invalidate()
        flushTimer = nil
        persistEvents()
    }

    func track(event: String, properties: [String: Any]) {
        let json = buildEventJson(event: event, properties: properties)
        queue.sync {
            if events.count >= config.maxStoredEvents {
                events.removeFirst()
            }
            events.append(json)
        }
    }

    func trackRaw(event: String, rawJson: String) {
        let json = """
        {"event":"\(event)","data":\(rawJson),"_project_id":"\(config.projectId)"}
        """
        queue.sync {
            events.append(json)
        }
    }

    func flush() {
        var batch: [String] = []
        queue.sync {
            let count = min(config.maxBatchSize, events.count)
            batch = Array(events.prefix(count))
            events.removeFirst(count)
        }

        guard !batch.isEmpty else { return }

        sendBatch(batch) { [weak self] success in
            if !success {
                self?.queue.sync {
                    self?.events.insert(contentsOf: batch, at: 0)
                }
                if self?.config.debug == true {
                    print("[Appvidence] Flush failed, re-queued \(batch.count) events")
                }
            }
        }
    }

    private func buildEventJson(event: String, properties: [String: Any]) -> String {
        let dict: [String: Any] = [
            "event": event,
            "project_id": config.projectId,
            "properties": properties,
        ]
        if let data = try? JSONSerialization.data(withJSONObject: dict),
           let json = String(data: data, encoding: .utf8) {
            return json
        }
        return "{\"event\":\"\(event)\"}"
    }

    private func sendBatch(_ batch: [String], completion: @escaping (Bool) -> Void) {
        let payload = """
        {"api_key":"\(config.apiKey)","batch":[\(batch.joined(separator: ","))]}
        """

        guard let url = URL(string: "\(config.endpoint)/events") else {
            completion(false)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.apiKey, forHTTPHeaderField: "X-API-Key")
        request.httpBody = payload.data(using: .utf8)
        request.timeoutInterval = 10

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                if self.config.debug {
                    print("[Appvidence] Send error: \(error.localizedDescription)")
                }
                completion(false)
                return
            }
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            completion(statusCode >= 200 && statusCode < 300)
        }.resume()
    }

    private func persistEvents() {
        queue.sync {
            guard !events.isEmpty else { return }
            let json = "[\(events.joined(separator: ","))]"
            try? json.data(using: .utf8)?.write(to: eventsFileURL)
        }
    }

    private func loadPersistedEvents() {
        guard FileManager.default.fileExists(atPath: eventsFileURL.path),
              let data = try? Data(contentsOf: eventsFileURL),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return
        }

        queue.sync {
            for item in array {
                if let jsonData = try? JSONSerialization.data(withJSONObject: item),
                   let json = String(data: jsonData, encoding: .utf8) {
                    events.append(json)
                }
            }
        }

        try? FileManager.default.removeItem(at: eventsFileURL)
    }
}
