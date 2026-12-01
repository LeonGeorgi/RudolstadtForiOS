import SwiftUI

/// Ready-to-display values shared by the app and the component gallery.
/// Domain models, localization and color policy are prepared by the caller.
struct ScheduleEventTileData {
    let artistName: String
    let timeText: String
    let tagText: String?
    let originText: String?
    let tagsText: String?
    let summaryText: String?
    let backgroundColor: Color
    let foregroundColor: Color
    let secondaryForegroundColor: Color
    let metadataColor: Color
    let tertiaryColor: Color
    let isSaved: Bool
    let rating: Int
    let ratingIconName: String?
    let friendBadgeText: String?
    let friendBadgeColor: Color
}

/// The visual tile only. Navigation, context menus and the full accessibility
/// description belong to the app's ScheduleTimelineEventCell adapter.
struct ScheduleEventTile: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let width: CGFloat
    let height: CGFloat
    let data: ScheduleEventTileData
    var likeIconName: String = "heart.fill"

    var body: some View {
        let layout = ScheduleEventTileLayout(
            width: width, height: height, contentPadding: horizontalContentPadding,
            hasRating: data.rating != 0, hasFriends: data.friendBadgeText != nil,
            hasTag: data.tagText != nil)
        let shape = RoundedRectangle(cornerRadius: min(4, max(0, height) / 3), style: .continuous)
        return ZStack(alignment: .topLeading) {
            if detailLevel == .compact {
                compactContent(layout: layout)
            } else {
                cardContent(showsTag: layout.showsTag)
                    .padding(.horizontal, horizontalContentPadding)
                    .frame(
                        width: width,
                        height: max(0, height - (showsFooterIndicators ? 24 : 0)),
                        alignment: .topLeading
                    )
                    .clipped()
            }

            statusIndicators(layout: layout)
        }
        .frame(width: max(0, width), height: max(0, height))
        .background(shape.fill(data.backgroundColor))
        .clipShape(shape)
        .contentShape(shape)
    }

    private func compactContent(layout: ScheduleEventTileLayout) -> some View {
        ZStack(alignment: .topLeading) {
            if let text = data.tagText {
                tagLabel(text)
                    .frame(
                        width: layout.tagFrame.width,
                        height: layout.tagFrame.height, alignment: .topLeading)
                    .clipped()
                    .transaction { $0.animation = nil }
                    .opacity(layout.showsTag ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .linear(duration: 0.12), value: layout.showsTag)
                    .position(x: layout.tagFrame.midX, y: layout.tagFrame.midY)
                    .transaction { $0.animation = nil }
            }
            compactTitle(layout: layout)
        }
    }

    private func compactTitle(layout: ScheduleEventTileLayout) -> some View {
        // Only opacity receives an animation; font and geometry always update immediately.
        Text(data.artistName)
            .font(.system(size: layout.titleFontSize, weight: .medium))
            .foregroundStyle(cellForegroundColor)
            .lineLimit(layout.titleLineLimit)
            .lineSpacing(1)
            .truncationMode(.tail)
            .multilineTextAlignment(.leading)
            .frame(
                width: layout.titleFrame.width,
                height: layout.titleFrame.height, alignment: .topLeading)
            .clipped()
            .transaction { $0.animation = nil }
            .opacity(layout.titleMode == .hidden ? 0 : 1)
            .animation(
                reduceMotion ? nil : .linear(duration: 0.12),
                value: layout.titleMode == .hidden)
            .position(x: layout.titleFrame.midX, y: layout.titleFrame.midY)
            .transaction { $0.animation = nil }
    }

    @ViewBuilder
    private func cardContent(showsTag: Bool) -> some View {
        VStack(alignment: contentHorizontalAlignment, spacing: 0) {
            if showsTag, let text = data.tagText {
                tagLabel(text)
                    .padding(.top, 2)
            }

            VStack(alignment: contentHorizontalAlignment, spacing: 0) {
                artistName
                    .layoutPriority(2)

                if detailLevel >= .time {
                    metadataText(data.timeText, weight: .medium)
                        .monospacedDigit()
                        .padding(.top, 4)
                        .layoutPriority(1)
                }

                if detailLevel >= .origin, let originText = data.originText {
                    metadataText(
                        originText,
                        lineLimit: originLineLimit
                    )
                    .padding(.top, detailLevel >= .discovery ? 8 : 4)
                }

                if detailLevel >= .discovery, let tagsText = data.tagsText {
                    metadataText(tagsText, weight: .medium, lineLimit: 2)
                        .padding(.top, 8)
                }

                if detailLevel >= .summary, let summaryText = data.summaryText {
                    Text(summaryText)
                        .font(.system(size: 10))
                        .foregroundStyle(tertiaryForegroundColor)
                        .lineLimit(summaryLineLimit)
                        .lineSpacing(1.5)
                        .multilineTextAlignment(contentTextAlignment)
                        .frame(
                            maxWidth: .infinity,
                            alignment: contentFrameAlignment
                        )
                        .padding(.top, 8)
                }
            }
            .padding(.top, showsTag ? 2 : detailedContentTopPadding)

            Spacer(minLength: 0)
        }
    }

    private func tagLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 8.5, weight: .semibold))
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
            .foregroundStyle(tagForegroundColor)
            .textCase(.uppercase)
            .lineLimit(1)
            .multilineTextAlignment(contentTextAlignment)
    }

    private var artistName: some View {
        Text(data.artistName)
            .font(
                .system(
                    size: usesLeadingLayout ? 13 : 11.5,
                    weight: usesLeadingLayout ? .semibold : .medium
                )
            )
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
            .foregroundStyle(cellForegroundColor)
            .lineLimit(2)
            .lineSpacing(1)
            .truncationMode(.tail)
            .multilineTextAlignment(contentTextAlignment)
            .padding(.vertical, 0.5)
    }

    private func metadataText(
        _ text: String,
        weight: Font.Weight = .regular,
        lineLimit: Int = 1
    ) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: weight))
            .foregroundStyle(metadataForegroundColor)
            .lineLimit(lineLimit)
            .lineSpacing(1)
            .multilineTextAlignment(contentTextAlignment)
            .frame(
                maxWidth: .infinity,
                alignment: contentFrameAlignment
            )
    }

    private var detailLevel: ScheduleEventTileDetailLevel {
        ScheduleEventTileDetailLevel(width: width, height: height)
    }

    private var usesLeadingLayout: Bool {
        detailLevel >= .origin
    }

    private var contentHorizontalAlignment: HorizontalAlignment {
        .leading
    }

    private var contentFrameAlignment: Alignment {
        .leading
    }

    private var contentTextAlignment: TextAlignment {
        .leading
    }

    private var horizontalContentPadding: CGFloat {
        switch detailLevel {
        case .compact, .time:
            return 4
        case .origin, .discovery, .summary:
            return 8
        }
    }

    private var detailedContentTopPadding: CGFloat {
        detailLevel >= .discovery ? 8 : 6
    }

    private var summaryLineLimit: Int {
        height >= 210 ? 4 : 2
    }

    private var originLineLimit: Int {
        detailLevel >= .discovery ? 2 : 1
    }

    private func statusIndicators(layout: ScheduleEventTileLayout) -> some View {
        ZStack(alignment: .topLeading) {
            if data.rating != 0 {
                Group {
                    if data.rating > 0 {
                        CompactRatingGlyph(
                            rating: data.rating, iconName: likeIconName,
                            color: data.isSaved ? cellForegroundColor : .red,
                            size: layout.indicatorSize * 0.75,
                            spread: layout.indicatorSize * 0.125,
                            haloColor: .clear)
                    } else {
                        Image(systemName: data.ratingIconName ?? "hand.thumbsdown.fill")
                            .font(.system(size: layout.indicatorSize * 0.75))
                            .foregroundStyle(cellSecondaryForegroundColor)
                    }
                }
                .frame(width: layout.indicatorSize, height: layout.indicatorSize)
                .clipped()
                .position(x: layout.ratingFrame.midX, y: layout.ratingFrame.midY)
            }

            if let text = data.friendBadgeText {
                friendBadgeBackground
                    .overlay {
                        Text(text)
                            .font(
                                .system(
                                    size: layout.indicatorSize * 4 / 9,
                                    weight: .medium, design: .rounded)
                            )
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .transaction { $0.animation = nil }
                            .opacity(layout.showsBadgeText ? 1 : 0)
                            .animation(
                                reduceMotion ? nil : .linear(duration: 0.12),
                                value: layout.showsBadgeText)
                    }
                    .frame(width: layout.indicatorSize, height: layout.indicatorSize)
                    .position(x: layout.friendFrame.midX, y: layout.friendFrame.midY)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .transaction { $0.animation = nil }
    }

    private var showsFooterIndicators: Bool {
        data.rating != 0 || data.friendBadgeText != nil
    }

    @ViewBuilder
    private var friendBadgeBackground: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            Circle().fill(data.friendBadgeColor.gradient)
        } else {
            Circle().fill(data.friendBadgeColor)
        }
    }

    private var cellForegroundColor: Color { data.foregroundColor }
    private var cellSecondaryForegroundColor: Color { data.secondaryForegroundColor }
    private var metadataForegroundColor: Color { data.metadataColor }
    private var tertiaryForegroundColor: Color { data.tertiaryColor }
    private var tagForegroundColor: Color { data.tertiaryColor }


}
