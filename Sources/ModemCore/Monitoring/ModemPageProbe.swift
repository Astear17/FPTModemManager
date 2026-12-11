import Foundation

public struct ModemPageProbe: Sendable, Equatable {
    public let statusCode: Int
    public let receivedAt: Date

    public init(statusCode: Int, receivedAt: Date) {
        self.statusCode = statusCode
        self.receivedAt = receivedAt
    }

    public var isSuccessful: Bool { statusCode == 200 }
}

public actor ModemPageProbeService {
    private let client: ModemHTTPClient?

    public init() {
        if let url = URL(string: "https://192.168.1.1") {
            client = ModemHTTPClient(baseURL: url)
        } else {
            client = nil
        }
    }

    public func refresh() async throws -> ModemPageProbe {
        guard let client else { throw URLError(.badURL) }
        let response = try await client.get("status_deviceinfo.asp")
        return ModemPageProbe(statusCode: response.statusCode, receivedAt: response.receivedAt)
    }
}
