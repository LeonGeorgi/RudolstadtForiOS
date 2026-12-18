import Foundation
import RudolstadtCore

enum FestivalConfiguration {
    static let year = Int(FestivalDefinitions.shared.currentYear)
    static let timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
}
