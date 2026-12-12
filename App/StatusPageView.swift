import SwiftUI
import ModemCore

struct StatusPageView: View {
    @ObservedObject var session: ModemSessionStore
    let title: String
    let page: String
    @State private var snapshot: PageSnapshot?
    var body: some View { NavigationStack { List { if let snapshot { ForEach(snapshot.variableOrder, id: \.self) { key in LabeledContent(key, value: snapshot.variables[key] ?? "") } } else { Text("Fetch this read-only page after authentication.").foregroundStyle(.secondary) } }.navigationTitle(title).toolbar { Button("Refresh") { Task { snapshot = await session.loadSnapshot(page) } } }.task { snapshot = await session.loadSnapshot(page) } } }
}
