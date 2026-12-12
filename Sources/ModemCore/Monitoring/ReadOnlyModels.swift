import Foundation

public struct ConnectedDevice: Sendable, Equatable, Identifiable { public let id: String; public let hostname: String?; public let ip: String?; public let mac: String?; public let interfaceType: String?; public let expiry: String? }
public struct EthernetPort: Sendable, Equatable, Identifiable { public let id: Int; public let status: String?; public let bitrate: String?; public let txPackets: String?; public let rxPackets: String?; public let txCRC: String?; public let rxCRC: String? }

public enum ReadOnlyPageParser {
    public static func devices(_ page: PageSnapshot) -> [ConnectedDevice] {
        page.indexedRows(prefix: "entry", fields: ["_hostname", "_ip", "_mac", "_interfacetype", "_80211v", "_expireday", "_expiretime"], countHint: "lease_num").enumerated().compactMap { index, row in
            guard !row.isEmpty else { return nil }; return ConnectedDevice(id: row["_mac"] ?? "entry\(index)", hostname: row["_hostname"], ip: row["_ip"], mac: row["_mac"], interfaceType: row["_interfacetype"], expiry: [row["_expireday"], row["_expiretime"]].compactMap { $0 }.joined(separator: " "))
        }
    }
    public static func ethernet(_ page: PageSnapshot) -> [EthernetPort] { (1...4).map { i in EthernetPort(id: i, status: page.variables["port\(i)_status"], bitrate: page.variables["port\(i)_current_bitrate"], txPackets: page.variables["eth\(i)_txpkts"], rxPackets: page.variables["eth\(i)_rxpkts"], txCRC: page.variables["eth\(i)_txcrc"], rxCRC: page.variables["eth\(i)_rxcrc"]) } }
    public static func logLines(_ page: PageSnapshot) -> [String] { page.variables["log"]?.split(whereSeparator: \.isNewline).map(String.init) ?? [] }
}
