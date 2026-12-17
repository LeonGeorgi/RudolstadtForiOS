import SwiftUI

struct RatingMarkerOption: Identifiable {
    let iconName: String
    let label: String
    var id: String { iconName }
}

struct RatingPaletteContent: View {
    let rating: Int
    let selectedIcon: String?
    let positiveIcon: String
    let accentColor: Color
    let title: String
    let resetLabel: String
    let markersTitle: String
    let alternativeOptions: [RatingMarkerOption]
    let positiveLabel: (Int) -> String
    let currentValueLabel: String
    let compact: Bool
    let reset: () -> Void
    let setRating: (Int) -> Void
    let setMarker: (String) -> Void
    private enum Layout {
        static let regularContentWidth: CGFloat = 250
        static let compactContentWidth: CGFloat = 220
        static let positiveButtonSize: CGFloat = 52
        static let positiveIconSize: CGFloat = 31
        static let compactPositiveButtonSize: CGFloat = 44
        static let compactPositiveIconSize: CGFloat = 27
        static let regularMarkerWidth: CGFloat = 78
        static let regularMarkerHeight: CGFloat = 68
        static let compactMarkerSize: CGFloat = 44
        static let markerSpacing: CGFloat = 8
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func positiveButtonSize(compact: Bool) -> CGFloat {
        compact
            ? Layout.compactPositiveButtonSize
            : Layout.positiveButtonSize
    }

    private func positiveIconSize(compact: Bool) -> CGFloat {
        compact
            ? Layout.compactPositiveIconSize
            : Layout.positiveIconSize
    }

    private func contentSpacing(compact: Bool) -> CGFloat {
        compact ? 6 : 14
    }

    private func contentPadding(compact: Bool) -> CGFloat {
        compact ? 10 : 16
    }

    var body: some View {
        paletteContent(compact: compact && !dynamicTypeSize.isAccessibilitySize)
    }

    private func paletteContent(compact: Bool) -> some View {
        VStack(
            alignment: .leading,
            spacing: contentSpacing(compact: compact)
        ) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.headline)
                    .accessibilityHeading(.h2)

                Spacer(minLength: 0)

                if rating != 0 {
                    Button {
                        reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise.circle")
                            .font(.system(size: 20, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text(resetLabel))
                }
            }

            HStack {
                Spacer(minLength: 0)

                RatingPositivePicker(
                    rating: rating,
                    iconName: positiveIcon,
                    buttonSize: positiveButtonSize(compact: compact),
                    iconSize: positiveIconSize(compact: compact),
                    label: positiveLabel, currentValueLabel: currentValueLabel
                ) { selectedRating in
                    setRating(selectedRating)
                }
                .padding(3)
                .background(
                    Color.secondary.opacity(0.08),
                    in: Capsule()
                )

                Spacer(minLength: 0)
            }

            Divider()

            Text(markersTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHeading(.h3)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 0) {
                    ForEach(alternativeOptions) { option in
                        if option.id != alternativeOptions.first?.id { Divider() }
                        markerRow(option)
                    }
                }
            } else {
                let width = compact ? Layout.compactMarkerSize : Layout.regularMarkerWidth
                let column = GridItem(.fixed(width), spacing: Layout.markerSpacing)
                LazyVGrid(columns: Array(repeating: column, count: 3), spacing: Layout.markerSpacing) {
                    ForEach(alternativeOptions) { option in
                        markerButton(for: option, compact: compact)
                    }
                }
            }
        }
        .frame(width: dynamicTypeSize.isAccessibilitySize ? nil
               : (compact ? Layout.compactContentWidth : Layout.regularContentWidth))
        .padding(contentPadding(compact: compact))
    }

    private func markerRow(_ option: RatingMarkerOption) -> some View {
        let selected = selectedIcon == option.iconName
        return Button {
            setMarker(option.iconName)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: option.iconName)
                    .font(.title3)
                    .frame(width: 32)
                    .foregroundStyle(selected ? accentColor : Color.secondary)
                Text(option.label)
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark").foregroundStyle(accentColor)
                }
            }
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(option.label))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func markerButton(for option: RatingMarkerOption, compact: Bool) -> some View {
        let icon = option.iconName
        let isSelected = selectedIcon == icon
        let label = option.label

        return Button {
            setMarker(icon)
        } label: {
            VStack(spacing: compact ? 0 : 5) {
                Image(systemName: icon)
                    .font(
                        .system(
                            size: compact ? 19 : 21,
                            weight: .semibold
                        )
                    )
                    .foregroundStyle(
                        isSelected ? accentColor : Color.secondary
                    )

                if !compact {
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(
                            isSelected ? accentColor : Color.primary
                        )
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
            }
            .frame(
                width: compact ? Layout.compactMarkerSize : Layout.regularMarkerWidth,
                height: compact ? Layout.compactMarkerSize : Layout.regularMarkerHeight
            )
            .background(
                isSelected
                    ? accentColor.opacity(0.12)
                    : Color.secondary.opacity(0.06),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? accentColor.opacity(0.45)
                            : Color.clear,
                        lineWidth: 1
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct RatingPositivePicker: View {
    let rating: Int
    let iconName: String
    let buttonSize: CGFloat
    let iconSize: CGFloat
    let label: (Int) -> String
    let currentValueLabel: String
    let setRating: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...3, id: \.self) { option in
                ratingButton(for: option)
            }
        }
        .accessibilityElement(children: .contain)
    }

    static func baseSymbolName(for iconName: String) -> String {
        iconName.hasSuffix(".fill") ? String(iconName.dropLast(".fill".count)) : iconName
    }

    private func ratingButton(for option: Int) -> some View {
        let isFilled = rating > 0 && rating >= option
        let isSelected = rating == option
        let symbolName =
            isFilled
            ? iconName
            : Self.baseSymbolName(for: iconName)

        return Button {
            setRating(option)
        } label: {
            Image(systemName: symbolName)
                .modifier(RatingSymbolTransition(symbolName: symbolName))
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(isFilled ? Color.red : Color.secondary)
                .frame(width: buttonSize, height: buttonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label(option)))
        .accessibilityValue(Text(currentValueLabel))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct RatingSymbolTransition: ViewModifier {
    let symbolName: String

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.contentTransition(.symbolEffect(.replace)).animation(.default, value: symbolName)
        } else {
            content
        }
    }
}
