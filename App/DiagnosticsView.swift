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
    @State private var client: ModemHTTPClient?
    @State private var tlsTrust: TLSTrust
    @State private var reachability: DiagnosticStatus = .notChecked
    @State private var tls: DiagnosticStatus = .notChecked
    @State private var authentication: DiagnosticStatus = .unknown("Unverified")
    @State private var sampleFetch: DiagnosticStatus = .notChecked
    @State private var message = ""
    @State private var copied = false
    @State private var isRunning = false
    @State private var activeTask: Task<Void, Never>?

    init(credentials: ModemCredentialStore) {
        self.credentials = credentials
        let trust = TLSTrust(modemHost: "192.168.1.1")
        _tlsTrust = State(initialValue: trust)
        let url = URL(string: "https://192.168.1.1")
        _client = State(initialValue: url.map { ModemHTTPClient(baseURL: $0, tlsTrust: trust) })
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
                    Button(isRunning ? "Checking modem page…" : "Check modem page") {
                        startDiagnostics()
                    }
                    .disabled(isRunning)
                    Button("Sign in and check device status") {
                        startDiagnostics(signIn: true)
                    }
                    .disabled(isRunning || !credentials.isConfigured)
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
            .onDisappear {
                activeTask?.cancel()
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

    private func startDiagnostics(signIn: Bool = false) {
        guard activeTask == nil else { return }
        activeTask = Task {
            await runDiagnostics(signIn: signIn)
            activeTask = nil
        }
    }

    private func runDiagnostics(signIn: Bool) async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        message = ""
        copied = false
        reachability = .running
        tls = .running
        authentication = .unknown("Unverified")
        sampleFetch = .running
        guard let client else {
            reachability = .failure("Modem URL unavailable")
            tls = .unknown("Not checked")
            sampleFetch = .failure("Page not fetched")
            return
        }
        do {
            var session = SessionState()
            var anonymousAccessDenied = false
            if signIn {
                let baseline = try await client.get("status_deviceinfo.asp")
                try Task.checkCancellation()
                anonymousAccessDenied = baseline.statusCode == 401 || LoginPageDetector.isLoginPage(baseline.body)
                session.setCredentials(username: credentials.username, password: credentials.password)
                let login = try await client.get("reqLogin", cookieHeader: session.cookieHeader)
                guard !Task.isCancelled else { return }
                guard (200..<400).contains(login.statusCode), !LoginPageDetector.isLoginPage(login.body) else {
                    reachability = .unknown("HTTP " + String(login.statusCode))
                    tls = .success("TLS accepted")
                    sampleFetch = .notChecked
                    message = "Sign-in did not establish a verified session."
                    return
                }
                session.captureSetCookie(login.responseCookies)
            }
            let response = try await client.get("status_deviceinfo.asp", cookieHeader: session.cookieHeader)
            guard !Task.isCancelled else { return }
            let probe = ModemPageProbe(statusCode: response.statusCode, receivedAt: response.receivedAt, responseBody: response.body)
            reachability = probe.isSuccessful ? .success("HTTP \(probe.statusCode)") : .unknown("HTTP \(probe.statusCode)")
            tls = .success("System trust or pinned modem certificate accepted")
            if anonymousAccessDenied && DeviceStatusEvidence.matches(response) {
                authentication = .success("Signed in and received device status")
            }
            if probe.isSuccessful {
                sampleFetch = .success("Fetched status_deviceinfo.asp (HTTP 200)")
            } else if probe.isLoginPage {
                sampleFetch = .failure("Login page returned (HTTP \(probe.statusCode))")
            } else {
                sampleFetch = .failure("status_deviceinfo.asp returned HTTP \(probe.statusCode)")
            }
        } catch {
            guard !Task.isCancelled else { return }
            if tlsTrust.pendingApproval != nil {
                reachability = .unknown("TLS trust required")
                tls = .failure("Certificate approval required")
            } else {
                reachability = .failure("No HTTP response")
                tls = .unknown("Trusted TLS connection unavailable")
            }
            sampleFetch = .failure("Page not fetched")
            message = "Check the local network and TLS trust. Authentication remains unverified."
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
