import SwiftUI

struct StageNumber: View {
    @Environment(\.colorScheme) private var colorScheme
    let stage: Stage
    let size: CGFloat
    let font: Font?

    init(stage: Stage, size: CGFloat, font: Font? = nil) {
        self.stage = stage
        self.size = size
        self.font = font
    }

    static func baseColor(for stageType: StageType) -> Color {
        switch stageType {
        case .festivalTicket:
            return .stageType1
        case .festivalAndDayTicket:
            return .stageType2
        case .other, .unknown:
            return .stageType3
        }
    }

    static func baseColor(for stage: Stage, colorScheme: ColorScheme = .light) -> Color {
        if let category = stage.admissionCategory {
            return .festivalCategory(tintHex: category.tintHex, darkTintHex: category.darkTintHex,
                                     colorScheme: colorScheme)
        }
        if let category = stage.mapCategory {
            return .festivalCategory(tintHex: category.tintHex, darkTintHex: category.darkTintHex,
                                     colorScheme: colorScheme)
        }
        if stage.displayCode == nil { return .festivalCategory(colorScheme: colorScheme) }
        return baseColor(for: stage.stageType)
    }

    private var backgroundColor: Color {
        return Self.baseColor(for: stage, colorScheme: colorScheme)
    }

    var body: some View {
        StageNumberBadge(
            code: stage.displayCode, systemImage: stage.mapCategory?.systemImageName ?? "mappin",
            backgroundColor: backgroundColor, size: size, font: font)
    }
}

#if DEBUG
@MainActor
private struct StageNumberPreviewShowcase: View {
    private var stages: [Stage] {
        Array(PreviewMockData.festivalData.stages.prefix(4)) + [stageWithoutNumber]
    }

    private var stageWithoutNumber: Stage {
        Stage(
            id: 9999,
            germanName: "Preview Ort",
            englishName: "Preview Location",
            germanDescription: nil,
            englishDescription: nil,
            stageNumber: nil,
            latitude: 50.72,
            longitude: 11.34,
            area: .example,
            stageType: .other
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(stages) { stage in
                HStack(spacing: 18) {
                    StageNumber(stage: stage, size: 18)
                    StageNumber(stage: stage, size: 30)
                    StageNumber(stage: stage, size: 44)

                    Text(stage.localizedName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding()
    }
}

struct StageNumber_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        StageNumberPreviewShowcase()
            .previewMockEnvironment(suiteName: "StageNumberPreview")
            .previewLayout(.sizeThatFits)
    }
}
#endif
