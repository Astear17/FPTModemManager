import Foundation

public protocol ModemTransport: Sendable {
    func get(_ path: String, cookieHeader: String?) async throws -> ModemResponse
}

extension ModemHTTPClient: ModemTransport {}
