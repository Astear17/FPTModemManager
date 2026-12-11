import Foundation

public enum ModemAuthenticationState: Sendable, Equatable {
    case unverified
    case authenticated
    case rejected
}

public struct ModemPageProbe: Sendable, Equatable {
    public let statusCode: Int
    public let receivedAt: Date
    public let isLoginPage: Bool

    public init(statusCode: Int, receivedAt: Date, responseBody: String) {
        self.statusCode = statusCode
        self.receivedAt = receivedAt
        self.isLoginPage = LoginPageDetector.isLoginPage(responseBody)
    }

    public var isSuccessful: Bool { statusCode == 200 && !isLoginPage }
    public var authentication: ModemAuthenticationState { .unverified }
}

public actor ModemPageProbeService {
    private let client: ModemHTTPClient?
    private let fetchProbe: (@Sendable () async throws -> ModemPageProbe)?

    public init() {
        if let url = URL(string: "https://192.168.1.1") {
            client = ModemHTTPClient(baseURL: url)
        } else {
            client = nil
        }
        fetchProbe = nil
    }

    init(fetchProbe: @escaping @Sendable () async throws -> ModemPageProbe) {
        client = nil
        self.fetchProbe = fetchProbe
    }

    public func refresh() async throws -> ModemPageProbe {
        if let fetchProbe { return try await fetchProbe() }
        guard let client else { throw URLError(.badURL) }
        let response = try await client.get("status_deviceinfo.asp")
        return ModemPageProbe(statusCode: response.statusCode, receivedAt: response.receivedAt, responseBody: response.body)
    }
}
