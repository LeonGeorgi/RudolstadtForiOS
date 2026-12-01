import SwiftUI

struct PlanWalkContent<RouteAction: View>: View {
    let walkingTime: String
    @ViewBuilder let routeAction: () -> RouteAction

    var body: some View {
        Text(walkingTime)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.primary.opacity(0.72))
            .padding(.leading, PlanTimelineLayout.rowInset)
            .padding(.trailing, PlanTimelineLayout.trailingControlSize)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .overlay(alignment: .trailing) {
                routeAction()
                    .offset(x: PlanTimelineLayout.trailingControlOffset)
            }
            .buttonStyle(.plain)
    }
}

struct PlanRouteIcon: View {
    let systemImage: String
    let accent: Color
    let backgroundColor: Color

    var body: some View {

        Image(systemName: systemImage)
            .font(.callout)
            .foregroundStyle(accent)
            .frame(width: 32, height: 32)
            .background(backgroundColor, in: Circle())
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}
