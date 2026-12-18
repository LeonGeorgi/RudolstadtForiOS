import SwiftUI

struct LocationListSection<Entry: Identifiable>: Identifiable {
    let id: String
    let title: String
    let entries: [Entry]
}

struct LocationList<Entry: Identifiable, SitePlanLink: View, Row: View>: View {
    let filter: (String) -> (sections: [LocationListSection<Entry>], ungrouped: [Entry])
    let sitePlanLink: SitePlanLink?
    var showsNavigation = true
    @State var searchText = ""
    @ViewBuilder let row: (Entry) -> Row

    var body: some View {
        let result = filter(searchText)
        let list = List {
            if let sitePlanLink { Section { sitePlanLink } }
            ForEach(result.sections) { section in
                Section(section.title) { ForEach(section.entries, content: row) }
            }
            ForEach(result.ungrouped, content: row)
        }
        if showsNavigation {
            list.searchable(text: $searchText).autocorrectionDisabled(true).navigationTitle("locations.title")
        } else {
            list
        }
    }
}

struct LocationListRowContent<Icon: View>: View {
    let title: String
    let note: String?
    @ViewBuilder let icon: () -> Icon

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                if let note = note { Text(note).font(.footnote).foregroundStyle(.secondary) }
            }
        } icon: {
            icon()
        }
    }
}
