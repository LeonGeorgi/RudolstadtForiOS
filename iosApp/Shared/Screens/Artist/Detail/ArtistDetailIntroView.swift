import Foundation

func artistDetailSummary(_ artist: Artist, isEnabled: Bool, locale: Locale) -> String? {
    guard isEnabled,
        let summary = artist.summary(locale: locale)?.trimmingCharacters(in: .whitespacesAndNewlines),
        !summary.isEmpty
    else { return nil }
    return summary
}
