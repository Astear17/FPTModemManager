import SwiftUI
import ModemCore

struct DashboardView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @ObservedObject var session: ModemSessionStore
    @State private var refreshing = false
    var body: some View {
        NavigationStack {
            Form {
                Section("Authenticated modem") {
                    LabeledContent("Session", value: session.status.label)
                    if refreshing { ProgressView("Refreshing…") }
                    if let date = session.lastUpdated { LabeledContent("Last updated", value: date.formatted(date: .abbreviated, time: .shortened)) }
                    if !session.message.isEmpty { Text(session.message).foregroundStyle(.secondary) }
                    if session.status == .authenticated {
                        Button("Refresh") { Task { await refreshAuthenticatedData() } }.disabled(refreshing)
                    } else {
                        Button("Sign in and refresh") { Task { await signInAndRefresh() } }.disabled(refreshing || !credentials.isConfigured)
                    }
                }
                if let info = session.deviceInfo {
                    Section("Device Info") {
                        if let value = info.model { LabeledContent("Model", value: value) }
                        if let value = info.serialNumber { LabeledContent("Serial", value: value) }
                        if let value = info.gponSerial { LabeledContent("GPON", value: value) }
                        if let value = info.uptime { LabeledContent("Uptime", value: value) }
                        if let value = info.cpuUsage { LabeledContent("CPU", value: value) }
                    }
                }
                Section("Scope") { Text("Only verified, read-only Device Info data is shown. Other categories remain unavailable until their response formats are established.").font(.footnote).foregroundStyle(.secondary) }
                Section("Explore") { NavigationLink("Modem features") { ModemFeatureCatalogView() } }
            }
            .navigationTitle("Dashboard")
        }
    }
    @MainActor private func refreshAuthenticatedData() async {
        guard !refreshing else { return }; refreshing = true; defer { refreshing = false }
        if session.status == .authenticated { await session.refresh() }
    }
    @MainActor private func signInAndRefresh() async {
        guard !refreshing, credentials.isConfigured else { return }; refreshing = true; defer { refreshing = false }
        await session.signIn(username: credentials.username, password: credentials.password)
    }
}

private extension SessionStatus {
    var label: String {
        switch self { case .signedOut: "Signed out"; case .verifying: "Verifying"; case .authenticated: "Authenticated"; case .unverified(let reason): "Unverified: \(reason)"; case .reauthenticationRequired(let reason): "Reauthentication required: \(reason)"; case .suspendedForSafety: "Suspended for safety" }
    }
}
