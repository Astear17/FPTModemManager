import Foundation

public struct ConnectedDevice: Sendable, Equatable, Identifiable { public let id: String; public let hostname: String?; public let ip: String?; public let mac: String?; public let interfaceType: String?; public let expiry: String? }
public struct EthernetPort: Sendable, Equatable, Identifiable { public let id: Int; public let status: String?; public let bitrate: String?; public let txPackets: String?; public let rxPackets: String?; public let txCRC: String?; public let rxCRC: String? }

public enum ReadOnlyPageParser {
    public static func devices(_ page: PageSnapshot) -> [ConnectedDevice] {
        let count = min(Int(page.variables["lease_num"] ?? "0") ?? 0, 512)
        return (0..<count).compactMap { index in
            let row: [String: String] = ["hostname", "ip", "mac", "interfacetype", "80211v", "expireday", "expiretime"].reduce(into: [:]) { result, field in if let value = page.variables["entry\(index)_\(field)"] { result[field] = value } }
            guard !row.isEmpty else { return nil }; return ConnectedDevice(id: row["mac"] ?? "entry\(index)", hostname: row["hostname"], ip: row["ip"], mac: row["mac"], interfaceType: row["interfacetype"], expiry: [row["expireday"], row["expiretime"]].compactMap { $0 }.joined(separator: " "))
        }
    }
    public static func ethernet(_ page: PageSnapshot) -> [EthernetPort] { (1...4).map { i in EthernetPort(id: i, status: page.variables["port\(i)_status"], bitrate: page.variables["port\(i)_current_bitrate"], txPackets: page.variables["eth\(i)_txpkts"], rxPackets: page.variables["eth\(i)_rxpkts"], txCRC: page.variables["eth\(i)_txcrc"], rxCRC: page.variables["eth\(i)_rxcrc"]) } }
    public static func logLines(_ page: PageSnapshot) -> [String] { page.variables["log"]?.split(whereSeparator: \.isNewline).map(String.init) ?? [] }
}
