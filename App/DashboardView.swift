import SwiftUI
import ModemCore

struct DashboardView: View {
    @State private var probeService = ModemPageProbeService()
    @State private var lastSuccess: ModemPageProbe?
    @State private var isRefreshing = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Local modem") {
                    if isRefreshing {
                        HStack {
                            ProgressView()
                            Text("Checking modem response…")
                        }
                    } else if lastSuccess != nil {
                        LabeledContent("Page response", value: "HTTP 200")
                    } else {
                        LabeledContent("Page response", value: "Not checked")
                    }

                    if let lastSuccess {
                        LabeledContent("Last successful response") {
                            Text(lastSuccess.receivedAt, format: .dateTime.day().month().year().hour().minute())
                        }
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.secondary)
                    }
                    Button("Refresh", action: { Task { await refresh() } })
                        .disabled(isRefreshing)
                }

                Section {
                    Text("This checks only whether the modem's device-info page responds. Model, WAN, Wi-Fi, connected devices, and login status remain unverified.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Dashboard")
            .task { await refresh() }
        }
    }

    @MainActor
    private func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let probe = try await probeService.refresh()
            if probe.isSuccessful {
                lastSuccess = probe
                errorMessage = nil
            } else if probe.isLoginPage {
                errorMessage = "The modem returned a login page. Authentication remains unverified; the last successful response remains visible."
            } else {
                errorMessage = "The modem returned HTTP \(probe.statusCode). The last successful response remains visible."
            }
        } catch {
            errorMessage = "The modem page could not be reached securely. Check the local network and Diagnostics."
        }
    }
}
