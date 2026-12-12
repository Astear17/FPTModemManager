
import SwiftUI
import ModemCore

@main
struct FPTModemManagerApp: App {
    @StateObject private var credentials = ModemCredentialStore()
    @StateObject private var session = ModemSessionStore()

    var body: some Scene {
        WindowGroup {
            RootView(credentials: credentials, session: session)
        }
    }
}

private struct RootView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @ObservedObject var session: ModemSessionStore

    var body: some View {
        Group {
            if credentials.isConfigured {
                TabView {
                    DiagnosticsView(credentials: credentials)
                        .tabItem { Label("Diagnostics", systemImage: "network") }
                    DashboardView(credentials: credentials, session: session)
                        .tabItem { Label("Dashboard", systemImage: "gauge") }
                    DevicesView(session: session)
                        .tabItem { Label("Devices", systemImage: "laptopcomputer.and.iphone") }
                    EthernetPortsView(session: session)
                        .tabItem { Label("Ports", systemImage: "cable.connector") }
                    StatusPageView(session: session, title: "WAN", page: "home_wan.asp")
                        .tabItem { Label("WAN", systemImage: "globe") }
                    StatusPageView(session: session, title: "LAN", page: "home_lan.asp")
                        .tabItem { Label("LAN", systemImage: "network") }
                    StatusPageView(session: session, title: "Wi‑Fi", page: "wifi_basic.asp")
                        .tabItem { Label("Wi‑Fi", systemImage: "wifi") }
                    RawExplorerView(session: session)
                        .tabItem { Label("Raw", systemImage: "list.bullet.rectangle") }
                    LogsView(session: session)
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
    @FocusState private var focusedField: Field?
    private enum Field { case username, password }

    var body: some View {
        NavigationStack {
            Form {
                Section("Connect to your modem") {
                    TextField("Modem username", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .username)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .password }
                    SecureField("Web login password", text: $password)
                        .textContentType(.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .password)
                        .submitLabel(.done)
                        .onSubmit(saveCredentials)
                    if !errorMessage.isEmpty { Text(errorMessage).foregroundStyle(.red) }
                    Button("Save credentials", action: saveCredentials)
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
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private func saveCredentials() {
        do {
            try credentials.save(username: username, password: password)
            errorMessage = ""
            password = ""
            focusedField = nil
        } catch {
            errorMessage = "Credentials could not be saved securely. Try again."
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
