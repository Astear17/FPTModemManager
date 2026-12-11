
import Foundation
import Security
import Combine

@MainActor
final class ModemCredentialStore: ObservableObject {
    @Published private(set) var username = ""
    @Published private(set) var password = ""

    private let service = "com.astear17.fptmodemmanager.credentials"
    private let usernameAccount = "modem-username"
    private let passwordAccount = "modem-password"

    init() {
        username = read(account: usernameAccount) ?? ""
        password = read(account: passwordAccount) ?? ""
        if password.isEmpty, let bundled = bundledPassword(), !bundled.isEmpty {
            do {
                try write(bundled, account: passwordAccount)
                password = bundled
            } catch {
                password = ""
            }
        }
    }

    var isConfigured: Bool { !username.isEmpty && !password.isEmpty }

    func save(username: String, password: String) throws {
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanUsername.isEmpty, !password.isEmpty else {
            throw CredentialStoreError.missingCredentials
        }
        try write(cleanUsername, account: usernameAccount)
        try write(password, account: passwordAccount)
        self.username = cleanUsername
        self.password = password
    }

    func clear() {
        delete(account: usernameAccount)
        delete(account: passwordAccount)
        username = ""
        password = ""
    }

    private func bundledPassword() -> String? {
        guard let url = Bundle.main.url(forResource: "modem_password", withExtension: "txt"),
              let data = try? Data(contentsOf: url),
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value.trimmingCharacters(in: .newlines)
    }

    private func read(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func write(_ value: String, account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let data = Data(value.utf8)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(item as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(addStatus))
            }
        } else if status != errSecSuccess {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    private func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

private enum CredentialStoreError: Error { case missingCredentials }
