import Foundation
import Combine
import ModemCore

@MainActor
final class ModemSessionStore: ObservableObject {
    @Published private(set) var status: SessionStatus = .signedOut
    @Published private(set) var deviceInfo: DeviceInfo?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var message = ""
    private let client: ModemHTTPClient
    private let session: AuthenticatedSession
    init() {
        let trust = TLSTrust(modemHost: "192.168.1.1")
        let client = ModemHTTPClient(baseURL: URL(string: "https://192.168.1.1")!, tlsTrust: trust)
        self.client = client
        self.session = AuthenticatedSession(client: client)
    }
    func signIn(username: String, password: String) async {
        status = .verifying; message = ""
        do {
            let baseline = try await client.get("status_deviceinfo.asp")
            guard baseline.statusCode == 401 || LoginPageDetector.isLoginPage(baseline.body) else { status = .unverified("Anonymous access was not denied"); return }
            let result = try await session.login(username: username, password: password)
            if case .activeUserInterstitial = result { status = await session.status; message = "Another administrator is active. No takeover was attempted."; return }
            let protected = try await session.get("status_deviceinfo.asp")
            guard await session.verify(protected) else { status = await session.status; message = "Protected Device Info markers were not verified; retry is available."; return }
            deviceInfo = DeviceInfoParser.parse(protected); lastUpdated = protected.receivedAt; status = .authenticated
        } catch { status = await session.status; if status == .verifying { status = .unverified("Network, TLS, or modem response error") }; message = "No credentials or cookie values are displayed. Retry is available." }
    }
    func refresh() async {
        guard status == .authenticated else { return }
        do { let response = try await session.get("status_deviceinfo.asp"); guard await session.verify(response) else { status = await session.status; return }; deviceInfo = DeviceInfoParser.parse(response); lastUpdated = response.receivedAt }
        catch { status = await session.status; message = "The modem could not be refreshed. Reauthentication is available." }
    }
    func loadSnapshot(_ path: String) async -> PageSnapshot? {
        guard status == .authenticated else { return nil }
        do { let response = try await session.get(path); guard response.statusCode == 200, !LoginPageDetector.isLoginPage(response.body) else { status = await session.status; return nil }; return JSVariableParser().parse(response.body, path: path, sensitive: true) }
        catch { message = "The modem page could not be loaded."; return nil }
    }
}
