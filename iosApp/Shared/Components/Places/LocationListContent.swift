import SwiftUI

struct LocationListSection<Entry: Identifiable>: Identifiable {
    let id: String
    let title: String
    let entries: [Entry]
}

struct LocationListContent<Entry: Identifiable, SitePlanLink: View, Row: View>: View {
    let sections: [LocationListSection<Entry>]
    let ungrouped: [Entry]
    let sitePlanLink: SitePlanLink?
    @Binding var searchText: String
    @ViewBuilder let row: (Entry) -> Row

    var body: some View {
        list
            .searchable(text: $searchText)
            .autocorrectionDisabled(true)
            .navigationTitle("locations.title")
    }

    var list: some View {
        List {
            if let sitePlanLink {
                Section { sitePlanLink }
            }
            ForEach(sections) { section in
                Section(section.title) { ForEach(section.entries, content: row) }
            }
            ForEach(ungrouped, content: row)
        }
    }
}

struct LocationSitePlanLabel: View {
    let title: String

    var body: some View {
        Label(title, systemImage: "map")
    }
}
