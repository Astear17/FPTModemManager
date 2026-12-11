import SwiftUI
import ModemCore

struct SettingsView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @State private var username = ""
    @State private var password = ""
    @State private var message = ""
    @State private var confirmsClearTrust = false

    private let tlsTrust = TLSTrust(modemHost: "192.168.1.1")

    var body: some View {
        NavigationStack {
            Form {
                Section("Modem credentials") {
                    TextField("Modem username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Web login password", text: $password)
                    Button("Save credentials") {
                        do {
                            try credentials.save(username: username, password: password)
                            message = "Credentials saved securely."
                        } catch {
                            message = "Enter both username and password."
                        }
                    }
                    if !message.isEmpty {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                }

                Section("Connection security") {
                    Button("Reset trusted modem certificate", role: .destructive) {
                        confirmsClearTrust = true
                    }
                    Text("If the modem uses a certificate that is not trusted by iOS, Diagnostics will ask for explicit approval. A changed certificate is blocked until it is reviewed again.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("App", value: "FPT MM")
                    Text("Unofficial project. Not affiliated with or endorsed by FPT.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Settings")
            .onAppear {
                username = credentials.username
                password = credentials.password
            }
            .confirmationDialog("Reset the modem certificate pin?", isPresented: $confirmsClearTrust) {
                Button("Reset certificate", role: .destructive) {
                    tlsTrust.resetTrust()
                    message = "The saved certificate pin was reset."
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The next connection may require reviewing and approving the modem certificate again.")
            }
        }
    }
}
