import SwiftUI
import ModemCore

struct LogsView: View {
    @ObservedObject var session: ModemSessionStore
    @State private var lines: [String] = []
    @State private var search = ""
    var body: some View {
        NavigationStack { List(filtered, id: \.self) { Text($0).font(.system(.footnote, design: .monospaced)).textSelection(.enabled) }.searchable(text: $search).navigationTitle("Logs").task { await load() }.refreshable { await load() } }
    }
    private var filtered: [String] { search.isEmpty ? lines : lines.filter { $0.localizedCaseInsensitiveContains(search) } }
    private func load() async { guard let page = await session.loadSnapshot("status_log.cgi") else { return }; lines = Array(ReadOnlyPageParser.logLines(page).suffix(5000)) }
}
