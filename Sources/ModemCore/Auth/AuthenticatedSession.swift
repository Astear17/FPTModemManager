import Foundation

public enum LoginResult: Sendable, Equatable { case normal, activeUserInterstitial }

public actor AuthenticatedSession {
    private let client: ModemHTTPClient
    private var state = SessionState()
    private var loggedIn = false
    public init(client: ModemHTTPClient) { self.client = client }
    public func login(username: String, password: String) async throws -> LoginResult {
        state.clear(); state.setCredentials(username: username, password: password)
        let response = try await client.get("reqLogin", cookieHeader: state.cookieHeader)
        if response.statusCode == 401 || response.body.contains("login_block.asp") {
            loggedIn = false; state.clear(); return .activeUserInterstitial
        }
        guard (200..<400).contains(response.statusCode), !LoginPageDetector.isLoginPage(response.body) else { throw URLError(.userAuthenticationRequired) }
        state.captureSetCookie(response.responseCookies); loggedIn = true; return .normal
    }
    public func get(_ endpoint: String) async throws -> ModemResponse {
        guard loggedIn, let cookie = state.cookieHeader else { throw URLError(.userAuthenticationRequired) }
        let response = try await client.get(endpoint, cookieHeader: cookie)
        if response.statusCode == 401 { loggedIn = false; state.clear() }
        return response
    }
    public func clear() { loggedIn = false; state.clear() }
}
