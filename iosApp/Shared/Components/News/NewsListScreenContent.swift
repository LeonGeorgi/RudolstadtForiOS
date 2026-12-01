import SwiftUI

enum NewsListDisplayState<Item> {
    case ready([Item])
    case loading
    case failed
    case unavailable
}

struct NewsListScreenContent<Item: Identifiable, Tip: View, Row: View>: View {
    let state: NewsListDisplayState<Item>
    var notices: [LocalizedStringKey] = []
    var allowsPullToRefresh = true
    var showsNavigation = true
    let isRead: (Item) -> Bool
    let onRefresh: () async -> Void
    let onToggleRead: (Item) -> Void
    let onMarkAllRead: () -> Void
    @ViewBuilder let tip: () -> Tip
    @ViewBuilder let row: (Item) -> Row

    @State private var isRefreshing = false
    @State private var isShowingMarkAllReadConfirmation = false

    var body: some View {
        if showsNavigation {
            screen
                .toolbar {
                    ToolbarItem(placement: actionsPlacement) { actionsMenu }
                }
                .navigationTitle("news.long")
                .confirmationDialog(
                    "news.mark_all_read.title",
                    isPresented: $isShowingMarkAllReadConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("news.mark_all_read.action", action: onMarkAllRead)
                    Button("news.mark_all_read.cancel", role: .cancel) {}
                } message: {
                    Text("news.mark_all_read.message")
                }
        } else {
            screen
        }
    }

    private var screen: some View {
        VStack(spacing: 0) {
            ForEach(notices.indices, id: \.self) { index in
                Text(notices[index])
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var actionsPlacement: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    private var actionsMenu: some View {
        Menu {
            Button {
                isRefreshing = true
                Task {
                    await onRefresh()
                    isRefreshing = false
                }
            } label: {
                Label("news.refresh.title", systemImage: "arrow.clockwise")
            }
            .disabled(isRefreshing)
            .accessibilityIdentifier("news-refresh")

            Button {
                isShowingMarkAllReadConfirmation = true
            } label: {
                Label("news.mark_all_read.action", systemImage: "checkmark.circle")
            }
            .disabled(!hasUnreadItems)
            .accessibilityIdentifier("news-mark-all-read")
        } label: {
            Image(systemName: "ellipsis")
        }
        .accessibilityLabel("news.actions.title")
        .accessibilityIdentifier("news-actions-menu")
    }

    private var hasUnreadItems: Bool {
        guard case .ready(let items) = state else { return false }
        return items.contains { !isRead($0) }
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .ready(let items) where items.isEmpty:
            Text("news.empty")
                .multilineTextAlignment(.center)
                .foregroundStyle(.gray)
                .padding(.bottom)
                .padding()
        case .ready(let items):
            if allowsPullToRefresh {
                list(items).refreshable { await onRefresh() }
            } else {
                list(items)
            }
        case .loading:
            ProgressView()
        case .failed:
            Text("news.error")
        case .unavailable:
            Text("news.error").foregroundStyle(.red)
        }
    }

    private func list(_ items: [Item]) -> some View {
        List {
            listTip
            ForEach(items) { item in
                row(item)
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            onToggleRead(item)
                        } label: {
                            Image(systemName: isRead(item) ? "envelope.badge" : "envelope.open")
                        }
                        .tint(.blue)
                    }
            }
        }
        .listStyle(.plain)
    }

    @ViewBuilder private var listTip: some View {
        let row = tip().listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
        if #available(macOS 13.0, *) {
            row.listRowSeparator(.hidden)
        } else {
            row
        }
    }
}

struct NewsListItemLink<Link: View>: View {
    let id: Int
    @ViewBuilder let link: () -> Link

    var body: some View {
        link()
            .buttonStyle(.plain)
            .accessibilityIdentifier("news-\(id)")
            .listRowInsets(.init(top: 2, leading: 16, bottom: 2, trailing: 16))
            .listRowBackground(Color.clear)
    }
}
