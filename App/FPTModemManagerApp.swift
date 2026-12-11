import SwiftUI
import ModemCore

@main
struct FPTModemManagerApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                DiagnosticsView()
                    .tabItem { Label("Diagnostics", systemImage: "network") }
                FoundationScreen(title: "Dashboard", symbol: "gauge")
                    .tabItem { Label("Dashboard", systemImage: "gauge") }
                FoundationScreen(title: "Devices", symbol: "laptopcomputer.and.iphone")
                    .tabItem { Label("Devices", systemImage: "laptopcomputer.and.iphone") }
                FoundationScreen(title: "Logs", symbol: "text.alignleft")
                    .tabItem { Label("Logs", systemImage: "text.alignleft") }
                FoundationScreen(title: "Settings", symbol: "gearshape")
                    .tabItem { Label("Settings", systemImage: "gearshape") }
            }
        }
    }
}

private struct FoundationScreen: View {
    let title: LocalizedStringKey
    let symbol: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView("Coming soon", systemImage: symbol)
                .navigationTitle(title)
        }
    }
}
