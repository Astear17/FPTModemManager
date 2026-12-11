import SwiftUI
import UIKit
import ModemCore

struct DiagnosticsView: View {
    @State private var client: ModemHTTPClient
    @State private var tlsTrust: TLSTrust
    @State private var username = ""
    @State private var password = ""
    @State private var reachability = "Not checked"
    @State private var tls = "Not checked"
    @State private var authentication = "Not attempted"
    @State private var sampleFetch = "Not attempted"
    @State private var message = ""
    @State private var copied = false
    @State private var asksRetry = false
    @State private var loginGuard = LoginGuard()
    @State private var session = SessionState()

    init() {
        let trust = TLSTrust(modemHost: "192.168.1.1")
        _tlsTrust = State(initialValue: trust)
        _client = State(initialValue: ModemHTTPClient(baseURL: URL(string: "https://192.168.1.1")!, tlsTrust: trust))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Connection diagnostics") {
                    LabeledContent("Modem reachability", value: reachability)
                    LabeledContent("TLS trust", value: tls)
                    LabeledContent("Authentication", value: authentication)
                    LabeledContent("Sample page fetch", value: sampleFetch)
                    if !message.isEmpty { Text(message).foregroundStyle(.secondary) }
                    Button("Check connection and sign in", action: { Task { await runDiagnostics(explicit: false) } })
                    if loginGuard.requiresExplicitConfirmation || authentication == "Login failed" {
                        Button("Confirm one login retry…") { asksRetry = true }
                    }
                    Button(copied ? "Diagnostics copied" : "Copy redacted diagnostics") { copyDiagnostics() }
                }

                Section("Credentials") {
                    TextField("Modem username", text: $username).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Web login password", text: $password)
                    Text("Credentials are used only for this connection attempt in this phase. They are not included in diagnostics.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                if let certificate = tlsTrust.pendingApproval {
                    Section("Certificate approval required") {
                        Text(certificate.isReplacement ? "The modem certificate changed since you last approved it. Verify your network before approving again." : "System certificate validation failed. Approve only if you are connected directly to your own modem.")
                            .foregroundStyle(.orange)
                        LabeledContent("Host", value: certificate.host)
                        LabeledContent("Subject", value: certificate.subject)
                        LabeledContent("Issuer", value: certificate.issuer)
                        LabeledContent("Valid from", value: certificate.validFrom.map(Self.date.string(from:)) ?? "Unknown")
                        LabeledContent("Valid until", value: certificate.validUntil.map(Self.date.string(from:)) ?? "Unknown")
                        Button("Trust this certificate for this modem") {
                            do { try tlsTrust.approvePendingCertificate(); tls = "Trusted on this device; check again to reconnect"; message = "Certificate pinned for 192.168.1.1. Press Check connection to retry." }
                            catch { tls = "Trust could not be saved"; message = "The certificate could not be stored securely." }
                        }
                    }
                }
            }
            .navigationTitle("Diagnostics")
            .confirmationDialog("Retry login once?", isPresented: $asksRetry, titleVisibility: .visible) {
                Button("Confirm retry") { Task { await runDiagnostics(explicit: true) } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("This sends one login request. The modem may lock accounts after repeated failures.") }
        }
    }

    private func runDiagnostics(explicit: Bool) async {
        message = ""
        do {
            let probe = try await client.get("login.asp")
            reachability = probe.statusCode == 200 ? "Reachable" : "HTTP \(probe.statusCode)"
            tls = "System trust or modem certificate pin accepted"
        } catch {
            if tlsTrust.pendingApproval != nil { tls = "Needs your certificate approval"; reachability = "Host responded; TLS trust not approved" }
            else { reachability = "Connection unavailable"; tls = "No trusted connection" }
            authentication = "Not attempted"
            sampleFetch = "Not attempted"
            message = "Check that this device is on the modem’s local network. Network and TLS errors do not count as a password failure."
            return
        }
        guard !username.isEmpty, !password.isEmpty else { message = "Enter the modem username and password to test authentication."; return }
        var guardState = loginGuard
        guard guardState.begin(explicitConfirmation: explicit) == .allowed else {
            message = "Login is paused after a previous failure. Confirm a single retry before trying again."
            loginGuard = guardState
            return
        }
        loginGuard = guardState
        session.setCredentials(username: username, password: password)
        password = ""
        do {
            let result = try await client.get("reqLogin", cookieHeader: session.cookieHeader)
            session.captureSetCookie(result.responseCookies)
            let status = try await client.get("status.asp", cookieHeader: session.cookieHeader)
            session.captureSetCookie(status.responseCookies)
            if LoginPageDetector.isLoginPage(status.body) {
                var failed = loginGuard; failed.recordFailure(); loginGuard = failed
                authentication = "Login failed"
                sampleFetch = "Not attempted"
                message = "The modem returned its login page. Check the credentials before confirming a retry."
                return
            }
            var succeeded = loginGuard; succeeded.recordSuccess(); loginGuard = succeeded
            authentication = "Response accepted (login behavior unverified on real modem)"
            let sample = try await client.get("status_deviceinfo.asp", cookieHeader: session.cookieHeader)
            session.captureSetCookie(sample.responseCookies)
            sampleFetch = sample.statusCode == 200 && !LoginPageDetector.isLoginPage(sample.body) ? "Fetched status_deviceinfo.asp" : "Login required or unexpected response"
        } catch {
            authentication = "Could not verify; network error is not treated as bad credentials"
            sampleFetch = "Not fetched"
            message = "The request failed before authentication could be confirmed. No automatic login retry was made."
        }
    }

    private func copyDiagnostics() {
        let report = ["FPT Modem Manager diagnostics", "Reachability: \(reachability)", "TLS: \(tls)", "Authentication: \(authentication)", "Sample fetch: \(sampleFetch)", "Host: modem local endpoint"].joined(separator: "\n")
        UIPasteboard.general.string = report
        copied = true
    }

    private static let date: DateFormatter = { let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f }()
}
