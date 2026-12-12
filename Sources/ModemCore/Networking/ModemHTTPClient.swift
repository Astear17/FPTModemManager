import Foundation

public struct ModemResponse: Sendable {
    public let path: String
    public let statusCode: Int
    public let body: String
    public let receivedAt: Date
    public let responseCookies: [String]
}

private actor RequestGate {
    private var active = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func acquire() async {
        if active < 2 { active += 1; return }
        await withCheckedContinuation { waiters.append($0) }
    }
    func release() {
        if waiters.isEmpty { active = max(0, active - 1) }
        else { waiters.removeFirst().resume() }
    }
}

enum ModemHTTPRequestFactory {
    static func makeRequest(url: URL, cookieHeader: String?) -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.httpBody = nil
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        return request
    }
}

public actor ModemHTTPClient {
    private let baseURL: URL
    private let allowlist = EndpointAllowlist()
    private let gate = RequestGate()
    private let session: URLSession
    private var failureCount = 0
    private let tlsTrust: TLSTrust

    public init(baseURL: URL, tlsTrust suppliedTrust: TLSTrust? = nil) {
        self.baseURL = baseURL
        let tlsTrust = suppliedTrust ?? TLSTrust(modemHost: baseURL.host ?? "")
        self.tlsTrust = tlsTrust
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 10
        config.httpAdditionalHeaders = ["Cache-Control": "no-cache"]
        session = URLSession(configuration: config, delegate: tlsTrust, delegateQueue: nil)
    }

    public func get(_ endpoint: String, cookieHeader: String? = nil) async throws -> ModemResponse {
        guard baseURL.scheme?.lowercased() == "https", baseURL.host == "192.168.1.1", baseURL.port == nil || baseURL.port == 443,
              baseURL.query == nil, baseURL.fragment == nil, baseURL.user == nil, baseURL.password == nil,
              baseURL.path.isEmpty || baseURL.path == "/" else { throw URLError(.unsupportedURL) }
        let path = endpoint.hasPrefix("/cgi-bin/") ? String(endpoint.dropFirst("/cgi-bin/".count)) : endpoint
        try allowlist.validate(path)
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { throw URLError(.badURL) }
        components.path = "/cgi-bin/\(path)"
        guard let url = components.url else { throw URLError(.badURL) }
        let request = ModemHTTPRequestFactory.makeRequest(url: url, cookieHeader: cookieHeader)
        if failureCount > 0 {
            let seconds = min(30.0, pow(2.0, Double(min(failureCount - 1, 5))))
            try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        }
        await gate.acquire()
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            await gate.release()
            if http.statusCode >= 500 { failureCount = min(failureCount + 1, 6) } else { failureCount = 0 }
            let headerFields = Dictionary(uniqueKeysWithValues: http.allHeaderFields.map { (String(describing: $0.key), String(describing: $0.value)) })
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url).map { "\($0.name)=\($0.value)" }
            return ModemResponse(path: path, statusCode: http.statusCode, body: GBKDecoder.decode(data), receivedAt: Date(), responseCookies: cookies)
        } catch {
            await gate.release(); failureCount = min(failureCount + 1, 6); throw error
        }
    }
}
