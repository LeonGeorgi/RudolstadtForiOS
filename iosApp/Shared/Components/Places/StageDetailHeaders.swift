import SwiftUI

struct StageLocationInfo<Links: View>: View {
    let description: String?
    var approximateLocationLabel: Text? = nil
    @ViewBuilder let links: () -> Links

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let description, !description.isEmpty {
                Text(description).font(.body).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let approximateLocationLabel {
                approximateLocationLabel.font(.footnote).foregroundStyle(.secondary)
            }
            links().font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StageDetailHeader<Badge: View, Tags: View, Info: View>: View {
    let title: String
    let showsInlineIdentity: Bool
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let badge: () -> Badge
    @ViewBuilder let tags: () -> Tags
    @ViewBuilder let info: () -> Info

    var body: some View {
        VStack(spacing: 10) {
            if showsInlineIdentity {
                tags()
                HStack(alignment: .center, spacing: 12) {
                    badge()
                    Text(title).font(.system(size: 32, weight: .bold, design: .rounded))
                        .lineLimit(3).minimumScaleFactor(0.78)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .modifier(StageTitleVisibility(onChange: onTitleVisibilityChange))
            }
            info().multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StageDetailSheetHeader<Badge: View, Info: View>: View {
    let title: String
    let metadata: String?
    let usesCompactHeader: Bool
    let approximateLocationLabel: Text?
    let hasLocationInfo: Bool
    let hasEvents: Bool
    let locationInfoLabel: Text
    let onTitleVisibilityChange: (Bool) -> Void
    @ViewBuilder let badge: () -> Badge
    @ViewBuilder let info: () -> Info
    @State var showsLocationInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !usesCompactHeader {
                HStack(spacing: 10) {
                    badge()
                    Text(title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .modifier(StageTitleVisibility(onChange: onTitleVisibilityChange))
                if let metadata {
                    Text(metadata).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let approximateLocationLabel {
                approximateLocationLabel.font(.caption).foregroundStyle(.secondary)
            }
            if hasLocationInfo {
                if hasEvents {
                    DisclosureGroup(isExpanded: $showsLocationInfo) {
                        info().padding(.top, 4)
                    } label: { locationInfoLabel }
                    .font(.subheadline)
                    .accessibilityIdentifier("stage-location-info")
                } else {
                    info()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StageDetailCompactTitle<Badge: View>: View {
    let title: String
    let metadata: String?
    @ViewBuilder let badge: () -> Badge

    var body: some View {
        HStack(spacing: 8) {
            badge()
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline).lineLimit(metadata == nil ? 2 : 1)
                if let metadata {
                    Text(metadata).font(.caption).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct StageTitleVisibility: ViewModifier {
    let onChange: (Bool) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.onScrollVisibilityChange(threshold: 0.1, onChange)
        } else {
            content
        }
    }
}
