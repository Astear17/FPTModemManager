import Foundation

public struct SensitiveKeys: Sendable {
    public let extraKeys: Set<String>
    public init(extraKeys: Set<String> = []) { self.extraKeys = Set(extraKeys.map { $0.lowercased() }) }
    public func isSensitive(_ key: String) -> Bool {
        let normalized = key.lowercased()
        if extraKeys.contains(normalized) { return true }
        if ["pwd", "password", "psk", "passphrase", "secret", "token", "authorization", "orgpwd", "pppoe_pwd", "pppoe_name", "ddnspwd", "ddns_name", "sambapwd", "admin_name", "username", "user_name", "sessionid", "cookie", "digest", "uid"].contains(where: normalized.contains) { return true }
        return normalized.contains("key") && (normalized.contains("wifi") || normalized.contains("wireless") || normalized.contains("crypto") || normalized.contains("wlan"))
    }
    public func mask(_ value: String, for key: String) -> String { isSensitive(key) && !value.isEmpty ? "••••••" : value }
    public func masked(_ snapshot: PageSnapshot) -> PageSnapshot {
        var variables: [String: String] = [:]
        for (key, value) in snapshot.variables { variables[key] = mask(value, for: key) }
        var arrays: [String: String] = [:]
        for (key, value) in snapshot.arrays { arrays[key] = mask(value, for: key) }
        return PageSnapshot(path: snapshot.path, fetchedAt: snapshot.fetchedAt, variables: variables, arrays: arrays, variableOrder: snapshot.variableOrder, rawLength: snapshot.rawLength)
    }
}

public enum LoginPageDetector {
    public static func isLoginPage(_ html: String) -> Bool {
        let lower = html.lowercased()
        let title = lower.range(of: #"<title>\s*login\s*</title>"#, options: .regularExpression) != nil
        let form = lower.range(of: #"<form\b[^>]*name\s*=\s*['\"]configform['\"]"#, options: .regularExpression) != nil
        return title && form && lower.contains("sha256.js")
    }
}
