import SwiftUI

struct ArtistOverviewEmptyMessage: View {
    let emptyMessageKey: LocalizedStringKey
    let searchTerm: String
    let clearFilters: (() -> Void)?

    init(_ emptyMessageKey: LocalizedStringKey, searchTerm: String = "", clearFilters: (() -> Void)? = nil) {
        self.emptyMessageKey = emptyMessageKey
        self.searchTerm = searchTerm
        self.clearFilters = clearFilters
    }

    var body: some View {
        let query = searchTerm.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(spacing: 8) {
            if !query.isEmpty {
                Text("artists.search.empty \(query)").font(.headline)
                Text("artists.search.hint").foregroundStyle(.secondary)
            } else if clearFilters != nil {
                Text("artists.filter.empty").font(.headline)
            } else {
                Text(emptyMessageKey).foregroundStyle(.secondary)
            }
            if let clearFilters {
                Button("filter.clear", action: clearFilters)
                    .buttonStyle(.borderless)
                    .frame(minHeight: 44)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
