import SwiftUI

struct StageNumberBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let code: String?
    var systemImage = "mappin"
    let backgroundColor: Color
    let size: CGFloat
    var font: Font? = nil

    private var defaultFont: Font {
        .system(size: size * (size <= 20 ? 0.56 : 0.46), weight: .semibold, design: .rounded)
    }

    var body: some View {
        Group {
            if let code = code {
                Text(code).font(font ?? defaultFont).minimumScaleFactor(0.7).lineLimit(1)
            } else {
                PlaceSymbol(systemName: systemImage, circleDiameter: size)
            }
        }
        .foregroundStyle(.white).frame(width: size, height: size)
        .background {
            Group {
                if #available(iOS 16.0, macOS 13.0, *) {
                    Circle().fill(backgroundColor.gradient)
                } else {
                    Circle().fill(backgroundColor)
                }
            }
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.65 : 0.35), radius: max(1.5, size * 0.08),
                x: 0, y: max(1, size * 0.05))
        }
        .overlay {
            Circle()
                .strokeBorder(
                    colorScheme == .dark ? Color.black : Color.white, lineWidth: max(1, size * 0.05))
        }
    }
}

struct PlaceSymbol: View {
    let systemName: String
    let circleDiameter: CGFloat

    var body: some View {
        Image(systemName: systemName).resizable().scaledToFit()
            .font(.system(size: circleDiameter, weight: .semibold))
            .frame(width: circleDiameter * 0.54, height: circleDiameter * 0.54)
    }
}

struct DetailStageBadgeData {
    var code: String?
    var systemImage = "mappin"
    var color: Color

    func view(size: CGFloat) -> StageNumberBadge {
        StageNumberBadge(code: code, systemImage: systemImage, backgroundColor: color, size: size)
    }
}
