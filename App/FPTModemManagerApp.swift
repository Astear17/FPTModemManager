import SwiftUI
import ModemCore

@main
struct FPTModemManagerApp: App {
    @StateObject private var credentials = ModemCredentialStore()

    var body: some Scene {
        WindowGroup {
            RootView(credentials: credentials)
        }
    }
}

private struct RootView: View {
    @ObservedObject var credentials: ModemCredentialStore

    var body: some View {
        Group {
            if credentials.isConfigured {
                TabView {
                    DiagnosticsView(credentials: credentials)
                        .tabItem { Label("Diagnostics", systemImage: "network") }
                    FoundationScreen(title: "Dashboard", symbol: "gauge")
                        .tabItem { Label("Dashboard", systemImage: "gauge") }
                    FoundationScreen(title: "Devices", symbol: "laptopcomputer.and.iphone")
                        .tabItem { Label("Devices", systemImage: "laptopcomputer.and.iphone") }
                    FoundationScreen(title: "Logs", symbol: "text.alignleft")
                        .tabItem { Label("Logs", systemImage: "text.alignleft") }
                    SettingsView(credentials: credentials)
                        .tabItem { Label("Settings", systemImage: "gearshape") }
                }
            } else {
                CredentialSetupView(credentials: credentials)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct CredentialSetupView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @State private var username = ""
    @State private var password = ""
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Connect to your modem") {
                    TextField("Modem username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Web login password", text: $password)
                    if !errorMessage.isEmpty {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                    Button("Save credentials") {
                        do {
                            try credentials.save(username: username, password: password)
                        } catch {
                            errorMessage = "Enter both username and password."
                        }
                    }
                    .disabled(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                }
                Section {
                    Text("Credentials are stored in this device’s Keychain. TLS certificate approval, if required by the modem, is handled separately when you connect.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("FPT MM")
            .onAppear {
                username = credentials.username
                password = credentials.password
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
