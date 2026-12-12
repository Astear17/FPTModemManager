import Foundation

public enum DeviceStatusEvidence {
    public static func matches(_ response: ModemResponse) -> Bool {
        guard response.path == "status_deviceinfo.asp", response.statusCode == 200,
              !LoginPageDetector.isLoginPage(response.body) else { return false }
        // IDs observed together on the protected Device Info page.
        return ["gpon_sn_id", "landns", "disconnectButton1"].allSatisfy { id in
            let pattern = #"(?i)\bid\s*=\s*["']"# + id + #"["']"#
            return response.body.range(of: pattern, options: .regularExpression) != nil
        }
    }
}
