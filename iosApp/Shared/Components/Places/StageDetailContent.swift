import SwiftUI

/// Page composition with prepared visibility flags. No festival data or navigation dependencies.
struct StageDetailContent<Map: View, Header: View, SheetHeader: View, Events: View, Nearby: View>: View {
    let showsMap: Bool
    let hasLocation: Bool
    let usesEdgeToEdgeHero: Bool
    let isPresentedInMapSheet: Bool
    let hasLocationInfo: Bool
    let locationIsApproximate: Bool
    let hasEvents: Bool
    let hasNearbyStages: Bool
    let isTitleVisible: Bool
    let unknownLocationLabel: Text
    @ViewBuilder let map: () -> Map
    @ViewBuilder let header: (Bool) -> Header
    @ViewBuilder let sheetHeader: () -> SheetHeader
    @ViewBuilder let events: () -> Events
    @ViewBuilder let nearby: () -> Nearby

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                mapSection
                headerSection
                if hasEvents { events().padding(.top, isPresentedInMapSheet ? 12 : 18) }
                if hasNearbyStages { nearby().padding(.top, 20) }
            }
            .padding(.bottom, 28)
        }
        .ignoresSafeArea(.container, edges: usesEdgeToEdgeHero ? .top : [])
        .modifier(DetailTopScrollEdgeEffect(isHidden: usesEdgeToEdgeHero && isTitleVisible))
    }

    @ViewBuilder
    private var mapSection: some View {
        if showsMap && hasLocation {
            map().padding(.top, usesEdgeToEdgeHero ? 0 : 16)
        } else if !hasLocation {
            Label { unknownLocationLabel } icon: { Image(systemName: "mappin.slash") }
                .foregroundStyle(.secondary).padding()
        }
    }

    @ViewBuilder
    private var headerSection: some View {
        if isPresentedInMapSheet {
            sheetHeader().padding(.horizontal, 16).padding(.top, 8)
        } else if !usesEdgeToEdgeHero || hasLocationInfo || locationIsApproximate {
            header(!usesEdgeToEdgeHero)
                .padding(.horizontal, 16)
                .padding(.top, usesEdgeToEdgeHero ? 16 : 20)
        }
    }
}
