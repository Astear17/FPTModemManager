
import SwiftUI
import ModemCore

struct SettingsView: View {
    @ObservedObject var credentials: ModemCredentialStore
    @State private var username = ""
    @State private var password = ""
    @State private var message = ""
    @State private var confirmsClearTrust = false
    @FocusState private var focusedField: Field?
    private enum Field { case username, password }
    private let tlsTrust = TLSTrust(modemHost: "192.168.1.1")

    var body: some View {
        NavigationStack {
            Form {
                Section("Modem credentials") {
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
                        .onSubmit { focusedField = nil }
                    Button("Save credentials", action: saveCredentials)
                        .disabled(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                    if !message.isEmpty { Text(message).font(.footnote).foregroundStyle(.secondary) }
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
            .onAppear {
                username = credentials.username
                password = ""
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

    private func saveCredentials() {
        do {
            try credentials.save(username: username, password: password)
            password = ""
            message = "Credentials saved securely."
            focusedField = nil
        } catch {
            message = "Could not save credentials securely. Try again."
        }
    }
}
