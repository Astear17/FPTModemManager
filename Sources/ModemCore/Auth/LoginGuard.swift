import Foundation

public struct LoginGuard: Sendable {
    public enum Decision: Equatable, Sendable { case allowed, blocked }
    private var attempted = false
    private var failed: Bool
    private let defaults: UserDefaults
    private let key: String
    public init(defaults: UserDefaults = .standard, key: String = "FPTModemManager.loginFailed") { self.defaults = defaults; self.key = key; failed = defaults.bool(forKey: key) }
    public var requiresExplicitConfirmation: Bool { failed }
    public mutating func begin(explicitConfirmation: Bool = false) -> Decision {
        if attempted && !explicitConfirmation { return .blocked }
        if failed && !explicitConfirmation { return .blocked }
        attempted = true
        return .allowed
    }
    public mutating func recordFailure() { failed = true; defaults.set(true, forKey: key) }
    public mutating func recordSuccess() { failed = false; defaults.set(false, forKey: key) }
}
