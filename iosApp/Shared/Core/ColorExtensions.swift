import SwiftUI

extension Color {
    static func festivalCategory(tintHex: String? = nil, darkTintHex: String? = nil,
                                 colorScheme: ColorScheme) -> Color {
        let hex = colorScheme == .dark ? darkTintHex ?? tintHex : tintHex
        return hex.flatMap { Color(festivalProfileHex: $0) }
            ?? .okhsl(h: 65.0 / 360.0, s: 0.7, l: colorScheme == .dark ? 0.60 : 0.48)
    }

    static func okhsl(
        h: Double,
        s: Double,
        l: Double,
        opacity: Double = 1
    ) -> Color {
        let rgb = OKHSLColorConverter.okhslToSRGB(
            .init(h: h, s: s, l: l)
        )

        return Color(
            .sRGB,
            red: clamped(rgb.r),
            green: clamped(rgb.g),
            blue: clamped(rgb.b),
            opacity: opacity
        )
    }

    private static func clamped(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }

    var prefersDarkForeground: Bool {
        #if os(iOS)
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        guard uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return false
        }

        let perceivedBrightness = (0.299 * red) + (0.587 * green) + (0.114 * blue)
        return perceivedBrightness > 0.68
        #else
        return false
        #endif
    }
}
