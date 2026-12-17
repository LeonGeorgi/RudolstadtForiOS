#if os(iOS)
import RudolstadtCore
import SwiftUI

struct FirebaseAccountKeyManagementView: View {
    @ObservedObject var store: FirebaseFriendsStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var replacingKey = false

    private var busy: Bool { store.isBusy }

    var body: some View {
        FirebaseAuthenticationGate(store: store) {
            if store.keys.current.isKeyAccount { keyManagementContent } else { Text("account.key.standalone_only") }
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { store.keys.hideKey() } }
    }

    private var keyManagementContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("account.key.management_footer").foregroundStyle(.secondary)
                FirebaseAccountButton(
                    title: LocalizedStringKey(store.keys.current.hasKey ? "account.key.replace" : "account.key.add")
                ) { replacingKey = true }
                .disabled(busy || store.keys.current.loading)
                Text("account.key.recovery_hint").foregroundStyle(.secondary)
                if store.keys.current.error != nil {
                    Button("account.key.retry") { store.keys.refresh() }.disabled(busy || store.keys.current.loading)
                }
                if store.keys.current.loading { ProgressView() }
                if let error = store.keys.current.error {
                    Text(LocalizedStringKey(error.localizationKey)).foregroundStyle(.red)
                }
            }
            .padding(24)
        }
        .background(Color(uiColor: .systemGroupedBackground)).navigationTitle("account.key.title")
        .navigationBarTitleDisplayMode(.inline).task(id: store.keys.current.uid) { store.keys.refresh() }
        .sheet(
            isPresented: Binding(get: { store.keys.current.displayedKey != nil }, set: { if !$0 { store.keys.hideKey() } })
        ) {
            NavigationStack {
                FirebaseAccountKeyContent(store: store).navigationTitle("account.key.your_key")
            }
        }
        .alert("account.key.replace_title", isPresented: $replacingKey) {
            Button(LocalizedStringKey(store.keys.current.hasKey ? "account.key.replace" : "account.key.add")) {
                store.keys.replaceKey()
            }
            Button("account.cancel", role: .cancel) {}
        } message: {
            Text("account.key.replace_warning")
        }
        .onDisappear { store.keys.hideKey() }
    }
}
#endif
