import SwiftUI

struct StageLocationInfo: View {
    let data: StageDetailScreenData
    var approximateLocationLabel: Text? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let description = data.description, !description.isEmpty {
                Text(description).font(.body).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let approximateLocationLabel {
                approximateLocationLabel.font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(data.links) { link in Link(link.title, destination: link.destination) }
                .font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StageDetailSheetHeader: View {
    let data: StageDetailScreenData
    let labels: StageDetailScreenLabels
    let hasEvents: Bool
    let onTitleVisibilityChange: (Bool) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State var showsLocationInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: 10) {
                    data.badge.view(size: 40)
                    Text(data.title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                .onDetailTitleVisibilityChange(onTitleVisibilityChange)
                if let metadata = data.metadata {
                    Text(metadata).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if data.locationIsApproximate {
                labels.approximateLocation.font(.caption).foregroundStyle(.secondary)
            }
            if data.hasLocationInfo {
                if hasEvents {
                    DisclosureGroup(isExpanded: $showsLocationInfo) {
                        StageLocationInfo(data: data).padding(.top, 4)
                    } label: {
                        labels.locationInformation
                    }
                    .font(.subheadline).accessibilityIdentifier("stage-location-info")
                } else {
                    StageLocationInfo(data: data)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StageDetailCompactTitle: View {
    let data: StageDetailScreenData

    var body: some View {
        HStack(spacing: 8) {
            data.badge.view(size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(data.title).font(.headline).lineLimit(data.metadata == nil ? 2 : 1)
                if let metadata = data.metadata {
                    Text(metadata).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }
}
