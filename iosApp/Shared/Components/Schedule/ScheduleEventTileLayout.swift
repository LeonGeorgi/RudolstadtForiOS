import SwiftUI

/// Geometry follows the pinch; text visibility changes only at discrete fit thresholds.
struct ScheduleEventTileLayout {
    enum TitleMode: Hashable {
        case hidden
        case inline
        case stacked
    }

    let ratingFrame: CGRect
    let friendFrame: CGRect
    let visibleFriendCount: Int
    let friendBadgeSize: CGFloat
    let friendBadgeSpacing: CGFloat
    let titleFrame: CGRect
    let titleMode: TitleMode
    let titleFontSize: CGFloat
    let titleLineLimit: Int
    let tagFrame: CGRect
    let showsTag: Bool
    let showsBadgeText: Bool

    var indicatorSize: CGFloat { ratingFrame.width }

    init(
        width: CGFloat, height: CGFloat, contentPadding: CGFloat = 4,
        hasRating: Bool = false, friendCount: Int = 0, hasTag: Bool = false
    ) {
        let width = max(0, width)
        let height = max(0, height)
        let size: CGFloat
        switch height {
        case ..<5: size = min(4, height)
        case ..<8: size = 4 + 2 * Self.progress(height, from: 5, to: 8)
        case ..<12: size = 6 + 2 * Self.progress(height, from: 8, to: 12)
        case ..<16: size = 8 + 4 * Self.progress(height, from: 12, to: 16)
        case ..<18: size = 12
        default: size = 12 + 4 * Self.progress(height, from: 18, to: 26)
        }
        let side = min(size, width / 2)
        let inset = min(contentPadding, side / 2, max(0, (width - side * 2) / 2))
        let centeredY = (height - side) / 2
        let footerY = max(0, height - side - 4)
        let footerProgress = Self.progress(height, from: 26, to: 38)
        let indicatorY = centeredY + (footerY - centeredY) * footerProgress
        ratingFrame = CGRect(x: inset, y: indicatorY, width: side, height: side)
        let hasFriends = friendCount > 0
        let leftLimit = hasRating ? ratingFrame.maxX + 2 : inset
        let available = max(0, width - inset - leftLimit)
        // Reserve room for the initials even at the narrowest timeline zoom.
        let overlap: CGFloat = 0.1875
        let minimum = min(side, 12)
        let capacity = minimum > 0 ? 1 + Int(max(0, available - minimum) / (minimum * (1 - overlap))) : 0
        visibleFriendCount = min(friendCount, capacity)
        let span = 1 + CGFloat(max(0, visibleFriendCount - 1)) * (1 - overlap)
        friendBadgeSize = min(side, available / span)
        friendBadgeSpacing = -overlap * friendBadgeSize
        let groupWidth = friendBadgeSize * span
        friendFrame = CGRect(
            x: width - inset - groupWidth, y: indicatorY + (side - friendBadgeSize) / 2,
            width: groupWidth, height: friendBadgeSize)

        let padding = min(contentPadding, 2)
        let verticalPadding: CGFloat = height < 20 ? 1 : 2
        showsTag = hasTag && width >= 54 && height >= 54
        tagFrame = CGRect(
            x: padding, y: verticalPadding, width: max(0, width - padding * 2), height: 11)
        let titleTop = verticalPadding + (showsTag ? tagFrame.height + 2 : 0)
        let left = hasRating ? ratingFrame.maxX + 2 : padding
        let right = hasFriends ? friendFrame.minX - 2 : width - padding
        let besideIcons = CGRect(
            x: left, y: titleTop, width: max(0, right - left),
            height: max(0, height - titleTop - verticalPadding))
        let aboveIcons = CGRect(
            x: padding, y: titleTop, width: max(0, width - padding * 2),
            height: max(0, indicatorY - 2 - titleTop))

        let above = hasRating || hasFriends ? Self.fittingTitle(in: aboveIcons) : nil
        // Two status symbols in a 48-pt column leave too little horizontal room for a name.
        let beside = hasRating && hasFriends && width < 64
            ? nil : Self.fittingTitle(in: besideIcons)
        let usesAbove: Bool
        if let above, let beside {
            // Prefer the full width above the footer; extra lines beside an icon
            // should not turn a tall card into an unnecessarily narrow text column.
            usesAbove = above.fontSize >= beside.fontSize
        } else {
            usesAbove = above != nil
        }
        if let title = usesAbove ? above : beside {
            titleFontSize = title.fontSize
            titleLineLimit = title.lines
            titleFrame = title.frame
            titleMode = usesAbove || (!hasRating && !hasFriends) ? .stacked : .inline
        } else {
            titleMode = .hidden
            titleFontSize = 8
            titleLineLimit = 1
            titleFrame = CGRect(
                x: padding, y: titleTop, width: max(0, width - padding * 2), height: 10)
        }
        showsBadgeText = friendBadgeSize >= 12
    }

    private struct TitleFit {
        let frame: CGRect
        let fontSize: CGFloat
        let lines: Int
    }

    private static func fittingTitle(in available: CGRect) -> TitleFit? {
        for fontSize: CGFloat in [11.5, 9.5, 8] {
            let lineHeight = ceil(fontSize * 1.25)
            guard available.height >= lineHeight, available.width >= fontSize * 2.5 else {
                continue
            }
            let lines = max(1, Int((available.height + 1) / (lineHeight + 1)))
            return TitleFit(
                frame: CGRect(
                    x: available.minX, y: available.minY,
                    width: available.width, height: lineHeight * CGFloat(lines) + CGFloat(lines - 1)),
                fontSize: fontSize, lines: lines)
        }
        return nil
    }

    private static func progress(_ value: CGFloat, from start: CGFloat, to end: CGFloat) -> CGFloat {
        min(max((value - start) / (end - start), 0), 1)
    }
}

enum ScheduleEventTileDetailLevel: Int, Comparable {
    case compact
    case time
    case origin
    case discovery
    case summary

    init(width: CGFloat, height: CGFloat) {
        switch (width, height) {
        case (128..., 168...):
            self = .summary
        case (70..., 148...):
            self = .discovery
        case (64..., 104...):
            self = .origin
        case (54..., 84...):
            self = .time
        default:
            self = .compact
        }
    }

    static func < (
        lhs: ScheduleEventTileDetailLevel,
        rhs: ScheduleEventTileDetailLevel
    ) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
