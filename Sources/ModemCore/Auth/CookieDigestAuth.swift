import Foundation
import CryptoKit

public struct CookieDigestAuth: AuthStrategy {
    public init() {}
    public func cookieHeader(username: String, password: String) -> String {
        "uid=\(digest(username)); psw=\(digest(password))"
    }
    private func digest(_ value: String) -> String { SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined() }
}
