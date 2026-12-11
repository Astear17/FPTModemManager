import Foundation
import Security

public struct TLSCertificateSummary: Sendable, Equatable {
    public let host: String
    public let subject: String
    public let issuer: String
    public let validFrom: Date?
    public let validUntil: Date?
    public let isReplacement: Bool
}

public enum CertificateDERPolicy {
    public static func accepts(systemTrusted: Bool, presentedDER: Data, pinnedDER: Data?) -> Bool {
        if let pinnedDER { return pinnedDER == presentedDER }
        return systemTrusted
    }
}

public final class TLSTrust: NSObject, URLSessionDelegate, URLSessionTaskDelegate, @unchecked Sendable {
    private let modemHost: String
    private let service = "com.astear17.FPTModemManager.tls"
    private let account: String
    private let lock = NSLock()
    private var pendingValue: TLSCertificateSummary?
    private var pendingDERValue: Data?

    public init(modemHost: String) { self.modemHost = modemHost.lowercased(); account = modemHost.lowercased(); super.init() }
    public var pendingApproval: TLSCertificateSummary? { lock.lock(); defer { lock.unlock() }; return pendingValue }

    public func approvePendingCertificate() throws {
        lock.lock(); let summary = pendingValue; let data = pendingDERValue; lock.unlock()
        guard let summary, summary.host == modemHost, let data else { throw URLError(.userAuthenticationRequired) }
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
        SecItemDelete(query as CFDictionary)
        var item = query; item[kSecValueData as String] = data; item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        lock.lock(); pendingValue = nil; pendingDERValue = nil; lock.unlock()
    }

    public func resetTrust() { SecItemDelete([kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account] as CFDictionary) }

    private func storedDER() -> Data? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust else { completionHandler(.performDefaultHandling, nil); return }
        let host = challenge.protectionSpace.host.lowercased()
        guard host == modemHost else { completionHandler(.performDefaultHandling, nil); return }
        guard let certificate = SecTrustGetCertificateAtIndex(trust, 0) else { completionHandler(.cancelAuthenticationChallenge, nil); return }
        let der = SecCertificateCopyData(certificate) as Data
        let pinned = storedDER()
        if let pinned {
            if CertificateDERPolicy.accepts(systemTrusted: false, presentedDER: der, pinnedDER: pinned) {
                completionHandler(.useCredential, URLCredential(trust: trust)); return
            }
        } else {
            var error: CFError?
            if SecTrustEvaluateWithError(trust, &error) { completionHandler(.useCredential, URLCredential(trust: trust)); return }
        }
        if pinned == nil && CertificateDERPolicy.accepts(systemTrusted: false, presentedDER: der, pinnedDER: nil) {
            completionHandler(.useCredential, URLCredential(trust: trust)); return
        }
        let values = SecCertificateCopyValues(certificate, nil, nil) as? [CFString: Any] ?? [:]
        func name(_ key: CFString) -> String {
            guard let entry = values[key] as? [CFString: Any] else { return "Unknown" }
            return String(describing: entry[kSecPropertyKeyValue] ?? "Unknown")
        }
        func date(_ key: CFString) -> Date? {
            guard let entry = values[key] as? [CFString: Any] else { return nil }
            return entry[kSecPropertyKeyValue] as? Date
        }
        let summary = TLSCertificateSummary(host: host, subject: name(kSecOIDX509V1SubjectName), issuer: name(kSecOIDX509V1IssuerName), validFrom: date(kSecOIDX509V1ValidityNotBefore), validUntil: date(kSecOIDX509V1ValidityNotAfter), isReplacement: pinned != nil)
        lock.lock(); pendingValue = summary; pendingDERValue = der; lock.unlock()
        completionHandler(.cancelAuthenticationChallenge, nil)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        // The observed modem pages and reqLogin response do not use HTTP redirects.
        // Reject redirects so URLSession cannot escape the fixed host/endpoint policy.
        completionHandler(nil)
    }
}
