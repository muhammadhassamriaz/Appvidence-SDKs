import Foundation

final class NetworkMonitor {

    private let config: AppvidenceConfig

    init(config: AppvidenceConfig) {
        self.config = config
    }

    func start() {
        URLProtocol.registerClass(AppvidenceURLProtocol.self)
    }

    func stop() {
        URLProtocol.unregisterClass(AppvidenceURLProtocol.self)
    }
}

public final class AppvidenceURLProtocol: URLProtocol {

    private static let handledKey = "AppvidenceHandled"
    private var dataTask: URLSessionDataTask?
    private var startTime: CFAbsoluteTime = 0
    private var responseData = Data()

    public override class func canInit(with request: URLRequest) -> Bool {
        guard URLProtocol.property(forKey: handledKey, in: request) == nil else {
            return false
        }
        return true
    }

    public override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    public override func startLoading() {
        startTime = CFAbsoluteTimeGetCurrent()

        guard let mutableRequest = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest else {
            client?.urlProtocol(self, didFailWithError: NSError(domain: "Appvidence", code: -1))
            return
        }
        URLProtocol.setProperty(true, forKey: Self.handledKey, in: mutableRequest)

        let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        dataTask = session.dataTask(with: mutableRequest as URLRequest)
        dataTask?.resume()
    }

    public override func stopLoading() {
        dataTask?.cancel()
    }

    fileprivate func trackCompletion(response: URLResponse?, error: Error?) {
        let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

        Appvidence.track("network_request", properties: [
            "url": request.url?.absoluteString ?? "",
            "method": request.httpMethod ?? "GET",
            "status_code": statusCode,
            "response_size": responseData.count,
            "duration_ms": Int(durationMs),
            "error": error?.localizedDescription as Any,
        ])
    }
}

extension AppvidenceURLProtocol: URLSessionDataDelegate {

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        responseData.append(data)
        client?.urlProtocol(self, didLoad: data)
    }

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask,
                           didReceive response: URLResponse,
                           completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        trackCompletion(response: task.response, error: error)
        if let error = error {
            client?.urlProtocol(self, didFailWithError: error)
        } else {
            client?.urlProtocolDidFinishLoading(self)
        }
    }
}

public extension Appvidence {

    static func trackNetworkRequest(
        url: String,
        method: String,
        statusCode: Int,
        requestSize: Int = 0,
        responseSize: Int = 0,
        durationMs: Int = 0,
        error: String? = nil
    ) {
        track("network_request", properties: [
            "url": url,
            "method": method,
            "status_code": statusCode,
            "request_size": requestSize,
            "response_size": responseSize,
            "duration_ms": durationMs,
            "error": error as Any,
        ])
    }
}
