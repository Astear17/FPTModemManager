import SwiftUI
import ModemCore

struct EthernetPortsView: View {
    @ObservedObject var session: ModemSessionStore
    @State private var ports: [EthernetPort] = []
    var body: some View { NavigationStack { List(ports) { port in Section("Port \(port.id)") { LabeledContent("Link", value: port.status ?? "Unavailable"); LabeledContent("Bitrate", value: port.bitrate ?? "Unavailable"); LabeledContent("TX packets", value: port.txPackets ?? "Unavailable"); LabeledContent("RX packets", value: port.rxPackets ?? "Unavailable"); LabeledContent("TX CRC", value: port.txCRC ?? "Unavailable"); LabeledContent("RX CRC", value: port.rxCRC ?? "Unavailable") } }.navigationTitle("Ethernet Ports").task { await load() }.refreshable { await load() } } }
    private func load() async { guard let page = await session.loadSnapshot("EthernetStatus.asp") else { return }; ports = ReadOnlyPageParser.ethernet(page) }
}
