import SwiftUI

// Shared app colors and environment; festival-specific overrides are supplied by the app.
extension Color {
    static let rudolstadt = Color("App Color")

    static let stageType1 = Color("Stage Type 1")
    static let stageType2 = Color("Stage Type 2")
    static let stageType3 = Color("Stage Type 3")

    init?(festivalProfileHex hex: String) {
        let cleanedHex = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        guard cleanedHex.count == 6, let hexValue = Int(cleanedHex, radix: 16) else {
            return nil
        }

        self.init(
            .sRGB,
            red: Double((hexValue >> 16) & 0xFF) / 255,
            green: Double((hexValue >> 8) & 0xFF) / 255,
            blue: Double(hexValue & 0xFF) / 255,
            opacity: 1
        )
    }
}

private struct FestivalAccentColorKey: EnvironmentKey {
    static let defaultValue = Color.rudolstadt
}

extension EnvironmentValues {
    /// The festival color shared by system controls and custom artwork.
    var festivalAccentColor: Color {
        get { self[FestivalAccentColorKey.self] }
        set { self[FestivalAccentColorKey.self] = newValue }
    }
}
