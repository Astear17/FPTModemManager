import SwiftUI
import UIKit
import ModemCore

private enum DiagnosticStatus {
    case notChecked, running
    case unknown(String)
    case success(String), failure(String)
    var text: String {
        switch self {
        case .notChecked: return "Not checked"
        case .running: return "Checking…"
        case .success(let text), .failure(let text), .unknown(let text): return text
        }
    }
}

struct DiagnosticsView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @State private var client: ModemHTTPClient
    @State private var tlsTrust: TLSTrust
    @State private var reachability: DiagnosticStatus = .notChecked
    @State private var tls: DiagnosticStatus = .notChecked
    @State private var authentication: DiagnosticStatus = .notChecked
    @State private var sampleFetch: DiagnosticStatus = .notChecked
    @State private var message = ""
    @State private var copied = false
    @State private var asksRetry = false
    @State private var isRunning = false
    @State private var activeTask: Task<Void, Never>?
    @State private var loginGuard = LoginGuard()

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
                    statusRow("Modem reachability", status: reachability)
                    statusRow("TLS trust", status: tls)
                    statusRow("Authentication", status: authentication)
                    statusRow("Sample page fetch", status: sampleFetch)
                    if !message.isEmpty { Text(message).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                    Button(isRunning ? "Checking connection…" : "Check connection and sign in") {
                        startDiagnostics(explicit: false)
                    }
                    .disabled(isRunning)
                    if loginGuard.requiresExplicitConfirmation {
                        Button("Confirm one login retry…") { asksRetry = true }
                            .disabled(isRunning)
                    }
                    Button(copied ? "Diagnostics copied" : "Copy redacted diagnostics") { copyDiagnostics() }
                        .disabled(isRunning)
                }
                if let certificate = tlsTrust.pendingApproval {
                    Section("Certificate approval required") {
                        Text(certificate.isReplacement
                             ? "The modem certificate changed since you last approved it. Verify your network before approving again."
                             : "iOS does not trust this modem certificate. Approve only while connected directly to your own modem.")
                            .foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                        LabeledContent("Host", value: certificate.host)
                        LabeledContent("Subject", value: certificate.subject)
                        LabeledContent("Issuer", value: certificate.issuer)
                        LabeledContent("Valid from", value: certificate.validFrom.map(Self.date.string(from:)) ?? "Unknown")
                        LabeledContent("Valid until", value: certificate.validUntil.map(Self.date.string(from:)) ?? "Unknown")
                        Button("Trust this certificate for this modem") {
                            do {
                                try tlsTrust.approvePendingCertificate()
                                tls = .success("Pinned on this device; check again to reconnect")
                                message = "Certificate saved for this modem only. Run the connection check again."
                            } catch {
                                tls = .failure("Could not save certificate")
                                message = "The certificate could not be stored securely."
                            }
                        }
                    }
                }
            }
            .navigationTitle("Diagnostics")
            .scrollDismissesKeyboard(.interactively)
            .confirmationDialog("Retry login once?", isPresented: $asksRetry, titleVisibility: .visible) {
                Button("Confirm retry") { startDiagnostics(explicit: true) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This sends one login request. The modem may lock accounts after repeated failures.")
            }
            .onDisappear {
                activeTask?.cancel()
                activeTask = nil
            }
        }
    }

    private func statusRow(_ title: LocalizedStringKey, status: DiagnosticStatus) -> some View {
        LabeledContent(title) {
            HStack(spacing: 6) {
                if case .running = status { ProgressView().controlSize(.small) }
                else if case .success = status { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                else if case .failure = status { Image(systemName: "xmark.circle.fill").foregroundStyle(.red) }
                else if case .unknown = status { Image(systemName: "questionmark.circle.fill").foregroundStyle(.secondary) }
                Text(status.text).multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func startDiagnostics(explicit: Bool) {
        guard activeTask == nil else { return }
        activeTask = Task {
            await runDiagnostics(explicit: explicit)
            activeTask = nil
        }
    }

    private func runDiagnostics(explicit: Bool) async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        message = ""
        reachability = .running
        tls = .running
        authentication = .notChecked
        sampleFetch = .notChecked
        do {
            let probe = try await client.get("login.asp")
            guard !Task.isCancelled else { return }
            reachability = .success("HTTP \(probe.statusCode)")
            tls = .success("System trust or pinned modem certificate accepted")
        } catch {
            guard !Task.isCancelled else { return }
            if tlsTrust.pendingApproval != nil {
                reachability = .success("Modem responded; certificate needs approval")
                tls = .failure("Certificate approval required")
            } else {
                reachability = .failure("No HTTP response")
                tls = .failure("Trusted TLS connection unavailable")
            }
            message = "Check that this device is connected to the modem’s local network. Network and TLS errors are not treated as password failures."
            return
        }
        guard !credentials.username.isEmpty, !credentials.password.isEmpty else {
            authentication = .failure("Not run: credentials are not set")
            message = "Configure the modem username and password in Settings."
            return
        }
        var guardState = loginGuard
        guard guardState.begin(explicitConfirmation: explicit) == .allowed else {
            authentication = .failure("Paused after a previous login failure")
            message = "Login is paused after a previous failure. Confirm one retry before trying again."
            loginGuard = guardState
            return
        }
        loginGuard = guardState
        authentication = .running
        var session = SessionState()
        defer { session.clear() }
        session.setCredentials(username: credentials.username, password: credentials.password)
        do {
            let result = try await client.get("reqLogin", cookieHeader: session.cookieHeader)
            guard !Task.isCancelled else { return }
            guard result.statusCode == 200 else {
                authentication = .failure("Login request returned HTTP \\(result.statusCode)")
                message = "The modem returned an HTTP error. It is not treated as a bad password."
                return
            }
            session.captureSetCookie(result.responseCookies)
            let status = try await client.get("status.asp", cookieHeader: session.cookieHeader)
            guard !Task.isCancelled else { return }
            session.captureSetCookie(status.responseCookies)
            guard status.statusCode == 200 else {
                authentication = .failure("Unexpected HTTP response (\\(status.statusCode))")
                message = "The modem returned an HTTP error. It is not treated as a bad password."
                return
            }
            if LoginPageDetector.isLoginPage(status.body) {
                var failed = loginGuard
                failed.recordFailure()
                loginGuard = failed
                authentication = .failure("Login page returned; credentials not accepted")
                message = "Check the saved credentials before confirming a retry."
                return
            }
            authentication = .unknown("Response received; login remains unverified")
            sampleFetch = .running
            do {
                let sample = try await client.get("status_deviceinfo.asp", cookieHeader: session.cookieHeader)
                guard !Task.isCancelled else { return }
                session.captureSetCookie(sample.responseCookies)
                if sample.statusCode == 200 && !LoginPageDetector.isLoginPage(sample.body) {
                    sampleFetch = .success("Fetched status_deviceinfo.asp (HTTP 200)")
                } else {
                    sampleFetch = .failure("Unexpected response (HTTP \(sample.statusCode))")
                }
            } catch {
                guard !Task.isCancelled else { return }
                sampleFetch = .failure("Sample request failed")
            }
        } catch {
            guard !Task.isCancelled else { return }
            authentication = .failure("Could not verify; request failed")
            sampleFetch = .failure("Sample page not fetched")
            message = "A request failed before the check completed. Network errors do not count as bad credentials."
        }
    }

    private func copyDiagnostics() {
        let report = [
            "FPT MM diagnostics",
            "Reachability: \(reachability.text)",
            "TLS: \(tls.text)",
            "Authentication: \(authentication.text)",
            "Sample fetch: \(sampleFetch.text)",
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
