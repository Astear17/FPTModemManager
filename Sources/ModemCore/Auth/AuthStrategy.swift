import Foundation

public protocol AuthStrategy: Sendable { func cookieHeader(username: String, password: String) -> String }
