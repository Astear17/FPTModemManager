import SwiftUI
import UIKit
import ModemCore

struct DiagnosticsView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @State private var client: ModemHTTPClient
    @State private var tlsTrust: TLSTrust
    @State private var reachability = "Not checked"
    @State private var tls = "Not checked"
    @State private var authentication = "Not attempted"
    @State private var sampleFetch = "Not attempted"
    @State private var message = ""
    @State private var copied = false
    @State private var asksRetry = false
    @State private var loginGuard = LoginGuard()
    @State private var session = SessionState()

    init(credentials: ModemCredentialStore) {
        self.credentials = credentials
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
                    if !message.isEmpty {
                        Text(message).foregroundStyle(.secondary)
                    }
                    Button("Check connection and sign in") {
                        Task { await runDiagnostics(explicit: !loginGuard.requiresExplicitConfirmation) }
                    }
                    if loginGuard.requiresExplicitConfirmation || authentication == "Login failed" {
                        Button("Confirm one login retry…") { asksRetry = true }
                    }
                    Button(copied ? "Diagnostics copied" : "Copy redacted diagnostics") {
                        copyDiagnostics()
                    }
                }

                if let certificate = tlsTrust.pendingApproval {
                    Section("Certificate approval required") {
                        Text(certificate.isReplacement
                             ? "The modem certificate changed since you last approved it. Verify your network before approving again."
                             : "iOS does not trust this modem certificate. Approve only while connected directly to your own modem.")
                            .foregroundStyle(.orange)
                        LabeledContent("Host", value: certificate.host)
                        LabeledContent("Subject", value: certificate.subject)
                        LabeledContent("Issuer", value: certificate.issuer)
                        LabeledContent("Valid from", value: certificate.validFrom.map(Self.date.string(from:)) ?? "Unknown")
                        LabeledContent("Valid until", value: certificate.validUntil.map(Self.date.string(from:)) ?? "Unknown")
                        Button("Trust this certificate for this modem") {
                            do {
                                try tlsTrust.approvePendingCertificate()
                                tls = "Pinned on this device"
                                message = "Certificate saved for this modem only. Run the connection check again."
                            } catch {
                                tls = "Could not save certificate"
                                message = "The certificate could not be stored securely."
                            }
                        }
                    }
                }
            }
            .navigationTitle("Diagnostics")
            .scrollDismissesKeyboard(.interactively)
            .confirmationDialog("Retry login once?", isPresented: $asksRetry, titleVisibility: .visible) {
                Button("Confirm retry") { Task { await runDiagnostics(explicit: true) } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This sends one login request. The modem may lock accounts after repeated failures.")
            }
        }
    }

    private func runDiagnostics(explicit: Bool) async {
        message = ""
        do {
            let probe = try await client.get("login.asp")
            reachability = probe.statusCode == 200 ? "Reachable" : "HTTP \(probe.statusCode)"
            tls = "Trusted connection established"
        } catch {
            if tlsTrust.pendingApproval != nil {
                tls = "Certificate approval required"
                reachability = "Host responded; certificate not trusted"
            } else {
                reachability = "Connection unavailable"
                tls = "No trusted connection"
            }
            authentication = "Not attempted"
            sampleFetch = "Not attempted"
            message = "Check that this device is connected to the modem’s local network. Network and TLS errors are not treated as password failures."
            return
        }

        guard !credentials.username.isEmpty, !credentials.password.isEmpty else {
            message = "Configure the modem username and password in Settings."
            return
        }

        var guardState = loginGuard
        guard guardState.begin(explicitConfirmation: explicit) == .allowed else {
            message = "Login is paused after a previous failure. Confirm one retry before trying again."
            loginGuard = guardState
            return
        }
        loginGuard = guardState

        session.setCredentials(username: credentials.username, password: credentials.password)
        do {
            let result = try await client.get("reqLogin", cookieHeader: session.cookieHeader)
            session.captureSetCookie(result.responseCookies)
            let status = try await client.get("status.asp", cookieHeader: session.cookieHeader)
            session.captureSetCookie(status.responseCookies)
            if LoginPageDetector.isLoginPage(status.body) {
                var failed = loginGuard
                failed.recordFailure()
                loginGuard = failed
                authentication = "Login failed"
                sampleFetch = "Not attempted"
                message = "The modem returned its login page. Check the credentials before confirming a retry."
                session.clear()
                return
            }

            var succeeded = loginGuard
            succeeded.recordSuccess()
            loginGuard = succeeded
            authentication = "Response accepted (real modem behavior unverified)"
            let sample = try await client.get("status_deviceinfo.asp", cookieHeader: session.cookieHeader)
            session.captureSetCookie(sample.responseCookies)
            sampleFetch = sample.statusCode == 200 && !LoginPageDetector.isLoginPage(sample.body)
                ? "Fetched status_deviceinfo.asp"
                : "Login required or unexpected response"
        } catch {
            authentication = "Could not verify; network error is not a credential failure"
            sampleFetch = "Not fetched"
            message = "The request failed before authentication could be confirmed. No automatic login retry was made."
        }
    }

    private func copyDiagnostics() {
        let report = [
            "FPT MM diagnostics",
            "Reachability: \(reachability)",
            "TLS: \(tls)",
            "Authentication: \(authentication)",
            "Sample fetch: \(sampleFetch)",
            "Host: modem local endpoint"
        ].joined(separator: "\n")
        UIPasteboard.general.string = report
        copied = true
    }

    private static let date: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
