import SwiftUI

struct FriendsEmptyView<Feedback: View>: View {
    let isBusy: Bool
    let createInvitation: () -> Void
    let scanCode: () -> Void
    @ViewBuilder let feedback: () -> Feedback

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 16) {
                        feedback()
                            .padding(.horizontal, 24)
                        introduction
                    }
                    .padding(.vertical, 28)
                    if scrollsActions { invitationActions }
                }
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            if !scrollsActions { invitationActions }
        }
        .background(Color(uiColor: .systemBackground))
        .tint(.rudolstadt)
    }

    private var scrollsActions: Bool {
        verticalSizeClass == .compact || typeSize.isAccessibilitySize
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 48) {
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .bottom) {
                    HStack(alignment: .top, spacing: 0) {
                        exampleBadge("Mia", hue: 300, diameter: width * 0.37)
                        Spacer(minLength: 0)
                        exampleBadge("Sam", hue: 75, diameter: width * 0.37)
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
                    exampleBadge("Lena", hue: 215, diameter: width * 0.46)
                }
            }
            .aspectRatio(2.09, contentMode: .fit)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                Text("friends.ui.empty")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("friends.ui.empty.description")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 480)
    }

    private func exampleBadge(_ name: String, hue: Double, diameter: CGFloat) -> some View {
        FestivalProfileBadgeAvatar(badge: FestivalProfileBadge(displayName: name, hue: hue), diameter: diameter)
    }

    private var invitationActions: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: "hand.raised.fill")
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("friends.global.sharing_summary")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            layout {
                Button(action: createInvitation) {
                    actionLabel("firebase.friends.invite", systemImage: "person.badge.plus")
                        .foregroundStyle(Color(uiColor: .systemBackground))
                }
                .buttonStyle(.borderedProminent)
                Button(action: scanCode) {
                    actionLabel("friends.ui.scan", systemImage: "qrcode.viewfinder")
                }
                .buttonStyle(.bordered)
                .tint(.primary)
            }
            .buttonBorderShape(.capsule)
            .disabled(isBusy)
        }
        .padding(.horizontal, 32)
        .padding(.top, 16)
        .padding(.bottom, 32)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity)
    }

    private func actionLabel(_ title: LocalizedStringKey, systemImage: String) -> some View {
        ViewThatFits(in: .horizontal) {
            Label(title, systemImage: systemImage)
                .fixedSize()
            Text(title)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline.weight(.semibold))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 38)
    }
}

#Preview {
    NavigationStack {
        FriendsEmptyView(isBusy: false, createInvitation: {}, scanCode: {}) { EmptyView() }
            .navigationTitle("firebase.friends.title")
    }
}
