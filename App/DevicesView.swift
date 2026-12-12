import SwiftUI
import ModemCore

struct DevicesView: View {
    @ObservedObject var session: ModemSessionStore
    @State private var devices: [ConnectedDevice] = []
    @State private var search = ""
    var body: some View {
        NavigationStack { List(filtered) { device in VStack(alignment: .leading) { Text(device.hostname ?? "Unknown host"); Text([device.ip, device.mac, device.interfaceType].compactMap { $0 }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary) } }.searchable(text: $search).navigationTitle("Devices").task { await load() }.refreshable { await load() } }
    }
    private var filtered: [ConnectedDevice] { search.isEmpty ? devices : devices.filter { ($0.hostname ?? "").localizedCaseInsensitiveContains(search) || ($0.ip ?? "").contains(search) || ($0.mac ?? "").localizedCaseInsensitiveContains(search) } }
    private func load() async { guard let page = await session.loadSnapshot("devicetable.asp") else { return }; devices = ReadOnlyPageParser.devices(page) }
}
