import Foundation

public enum LoginResult: Sendable, Equatable { case normal, activeUserInterstitial, unverified(String) }
public enum SessionStatus: Sendable, Equatable { case signedOut, verifying, authenticated, unverified(String), reauthenticationRequired(String), suspendedForSafety }

public actor AuthenticatedSession {
    private let client: any ModemTransport
    private var state = SessionState()
    private var loggedIn = false
    private(set) public var status: SessionStatus = .signedOut
    public init(client: any ModemTransport) { self.client = client }
    public func login(username: String, password: String) async throws -> LoginResult {
        loggedIn = false; state.clear(); state.setCredentials(username: username, password: password); status = .verifying
        let response = try await client.get("reqLogin", cookieHeader: state.cookieHeader)
        if response.statusCode == 401 || response.body.contains("login_block.asp") {
            loggedIn = false; state.clear(); status = .unverified("Another modem administrator is active"); return .activeUserInterstitial
        }
        guard (200..<400).contains(response.statusCode), !LoginPageDetector.isLoginPage(response.body) else { loggedIn = false; state.clear(); status = .reauthenticationRequired("Login response did not establish a session"); return .unverified("Login response was not a verified session") }
        state.captureSetCookie(response.responseCookies); loggedIn = true; return .normal
    }
    public func get(_ endpoint: String) async throws -> ModemResponse {
        guard loggedIn, let cookie = state.cookieHeader, status == .authenticated || status == .verifying else { throw URLError(.userAuthenticationRequired) }
        let response = try await client.get(endpoint, cookieHeader: cookie)
        if response.statusCode == 401 || LoginPageDetector.isLoginPage(response.body) { loggedIn = false; state.clear(); status = .reauthenticationRequired("The authenticated session is no longer valid") }
        return response
    }
    public func verify(_ response: ModemResponse) -> Bool {
        guard response.statusCode == 200, DeviceStatusEvidence.matches(response) else { loggedIn = false; state.clear(); status = .reauthenticationRequired("Protected Device Info was not verified") ; return false }
        loggedIn = true; status = .authenticated; return true
    }
    public func clear() { loggedIn = false; state.clear(); status = .signedOut }
}
