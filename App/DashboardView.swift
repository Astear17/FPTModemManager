import SwiftUI
import ModemCore

struct DashboardView: View {
    @State private var probeService = ModemPageProbeService()
    @State private var probeHistory = ModemProbeHistory()

    private var isRefreshing: Bool { probeHistory.latestAttempt == .checking }

    var body: some View {
        NavigationStack {
            Form {
                Section("Local modem") {
                    if isRefreshing {
                        HStack {
                            ProgressView()
                            Text("Checking modem response…")
                        }
                    } else {
                        LabeledContent("Latest page response", value: latestResponseText)
                    }

                    if let lastSuccess = probeHistory.lastSuccessfulResponseAt {
                        LabeledContent("Last successful response") {
                            Text(lastSuccess, format: .dateTime.day().month().year().hour().minute())
                        }
                    }
                    if let detail = responseDetail {
                        Text(detail)
                            .foregroundStyle(.secondary)
                    }
                    Button("Refresh", action: { Task { await refresh() } })
                        .disabled(isRefreshing)
                }

                Section("Explore") {
                    NavigationLink("Modem features") {
                        ModemFeatureCatalogView()
                    }
                }

                Section {
                    Text("This checks only whether the modem's device-info page responds. Stored credentials have not been submitted or verified. Model, WAN, Wi-Fi, and connected devices remain unverified.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Dashboard")
            .task { await refresh() }
        }
    }

    private var latestResponseText: String {
        switch probeHistory.latestAttempt {
        case .neverChecked: return "Not checked"
        case .checking: return "Checking…"
        case .http(let statusCode, _): return "HTTP \(statusCode)"
        case .transportFailure: return "Network or TLS error"
        }
    }

    private var responseDetail: String? {
        switch probeHistory.latestAttempt {
        case .http(_, true):
            return "The modem returned a login page. Authentication remains unverified."
        case .http(let statusCode, false) where statusCode != 200:
            return "The modem returned HTTP \(statusCode). Authentication remains unverified."
        case .transportFailure:
            return "No HTTP response was received. Check the local network and Diagnostics."
        default:
            return nil
        }
    }

    @MainActor
    private func refresh() async {
        guard !isRefreshing else { return }
        probeHistory.begin()
        do {
            let probe = try await probeService.refresh()
            probeHistory.record(probe)
        } catch {
            probeHistory.recordTransportFailure()
        }
    }
}
