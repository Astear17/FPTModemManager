import Foundation

public struct SessionState: Sendable {
    private(set) public var cookieHeader: String?
    public init() {}
    public mutating func setCredentials(username: String, password: String, strategy: any AuthStrategy = CookieDigestAuth()) { cookieHeader = strategy.cookieHeader(username: username, password: password) }
    public mutating func captureSetCookie(_ fields: [String]) {
        let extra = fields.compactMap { $0.split(separator: ";", maxSplits: 1).first.map(String.init) }.filter { !$0.isEmpty }
        guard !extra.isEmpty else { return }
        cookieHeader = ([cookieHeader].compactMap { $0 } + extra).joined(separator: "; ")
    }
    public mutating func clear() { cookieHeader = nil }
}
