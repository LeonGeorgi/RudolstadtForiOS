import SwiftUI

struct PlanRecommendationOutline: ViewModifier {
    let isSaved: Bool
    let accent: Color

    func body(content: Content) -> some View {
        content
            .overlay {
                if !isSaved {
                    RoundedRectangle(cornerRadius: PlanTimelineLayout.cardRadius, style: .circular)
                        .strokeBorder(accent.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .padding(.leading, -PlanTimelineLayout.rowInset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}
