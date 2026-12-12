import SwiftUI
import ModemCore

struct RawExplorerView: View {
    @ObservedObject var session: ModemSessionStore
    @State private var page = "status_deviceinfo.asp"
    @State private var search = ""
    @State private var snapshot: PageSnapshot?
    private let pages = ["status_deviceinfo.asp", "devicetable.asp", "EthernetStatus.asp", "wirelessSignal.asp", "wifi_basic.asp", "home_lan.asp", "home_wan.asp", "status_log.cgi"]
    var body: some View {
        NavigationStack { Form { Section("Page") { Picker("Allowlisted page", selection: $page) { ForEach(pages, id: \.self, content: Text.init) }; Button("Fetch selected page") { Task { snapshot = await session.loadSnapshot(page) } } }
            if let snapshot { Section("Variables") { TextField("Search", text: $search); ForEach(snapshot.variableOrder.filter { search.isEmpty || $0.localizedCaseInsensitiveContains(search) }, id: \.self) { key in LabeledContent(key, value: snapshot.variables[key] ?? "") } } }
        }.navigationTitle("Raw Explorer") }
    }
}
