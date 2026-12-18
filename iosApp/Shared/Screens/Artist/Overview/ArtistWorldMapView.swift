import MapKit
import SwiftUI

struct ArtistWorldMapView: View {
    let artistCountsByCountryCode: [String: Int]

    var navigate: ((AppNavigationRoute) -> Void)? = nil
    @State private var showsGlobe = true
    @State private var countryFocusTrigger = 0
    @State private var sheetNavigation = MapSheetNavigation<String>()
    @State private var sheetDetent: PresentationDetent = .medium
    @StateObject private var overlayLoader = GeoJSONCountryOverlayLoader.worldMapShared

    static func preloadResources() {
        let overlayLoader = GeoJSONCountryOverlayLoader.worldMapShared
        overlayLoader.loadIfNeeded()
    }

    var body: some View {
        Group {
            if artistCountsByCountryCode.isEmpty {
                VStack {
                    Spacer()
                    Text("artists.map.empty").multilineTextAlignment(.center).foregroundStyle(.secondary)
                        .padding(.horizontal, 24)
                    Spacer()
                }
            } else {
                ZStack {
                    #if os(iOS)
                    ArtistMapKitWorldMap(
                        artistCountsByCountryCode: artistCountsByCountryCode,
                        loadedMap: overlayLoader.loadedMap, selectedCountryCode: sheetNavigation.selection,
                        showsGlobe: showsGlobe, focusTrigger: countryFocusTrigger
                    ) { countryCode in
                        if sheetNavigation.selection == nil { sheetDetent = .medium }
                        sheetNavigation.select(countryCode)
                        countryFocusTrigger += 1
                    }
                    .ignoresSafeArea().frame(maxWidth: .infinity, maxHeight: .infinity)
                    #else
                    ArtistMacWorldMap(
                        artistCountsByCountryCode: artistCountsByCountryCode,
                        loadedMap: overlayLoader.loadedMap, selectedCountryCode: sheetNavigation.selection,
                        showsGlobe: showsGlobe
                    ) { countryCode in
                        if sheetNavigation.selection == nil { sheetDetent = .medium }
                        sheetNavigation.select(countryCode)
                    }
                    .ignoresSafeArea().frame(maxWidth: .infinity, maxHeight: .infinity)
                    #endif

                    if overlayLoader.isLoading {
                        loadingOverlay
                    } else if overlayLoader.hasFailed {
                        loadingFailureOverlay
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityIdentifier("artist-world-map")
        .toolbar {
            if !artistCountsByCountryCode.isEmpty {
                ToolbarItem(id: "artist-world-map-projection", placement: .topBarTrailing) {
                    Button {
                        withAnimation { showsGlobe.toggle() }
                    } label: {
                        Label(
                            showsGlobe
                                ? LocalizedStringKey("artists.map.show_flat")
                                : LocalizedStringKey("artists.map.show_globe"),
                            systemImage: showsGlobe ? "map" : "globe.europe.africa")
                    }
                    .labelStyle(.iconOnly).accessibilityIdentifier("artist-world-map-projection-toggle")
                }
            }
        }
        .sheet(
            isPresented: $sheetNavigation.isSheetPresented,
            onDismiss: { if let route = sheetNavigation.sheetDismissed() { navigate?(route) } }
        ) {
            Group {
                if let country = sheetNavigation.selection {
                    ArtistWorldMapCountrySheet(countryCode: country) { route in sheetNavigation.open(route) }
                        .id(country)
                }
            }
            #if os(iOS)
            .environment(\.isPresentedInMapSheet, true)
            #endif
            .presentationDetents([.medium, .large], selection: $sheetDetent)
            .presentationDragIndicator(.visible)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
        .onAppear {
            sheetNavigation.returnToMap()
            if sheetNavigation.selection != nil { countryFocusTrigger += 1 }
        }
        .onChange(of: artistCountsByCountryCode) { _, counts in
            if let country = sheetNavigation.selection, counts[country] == nil {
                sheetNavigation.clearSelection()
            }
        }
        .task { overlayLoader.loadIfNeeded() }
    }

    private var loadingOverlay: some View {
        VStack(spacing: 8) {
            ProgressView().controlSize(.regular)
            Text("artists.map.loading").font(.subheadline.weight(.semibold))
            Text("artists.map.loading.subtitle").font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private var loadingFailureOverlay: some View {
        Text("artists.map.loading.failed").font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
            .padding(.horizontal, 18).padding(.vertical, 14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

private struct ArtistWorldMapCountrySheet: View {
    @Environment(\.dismiss) private var dismiss
    let countryCode: String
    let onSelectArtist: (AppNavigationRoute) -> Void
    @State private var path: [AppNavigationRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            ArtistCountryListRouteView(
                countryCode: countryCode, showsCountryPreview: false, onSelectArtist: onSelectArtist
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("common.close")
                }
            }
            .navigationDestination(for: AppNavigationRoute.self) { route in
                AppNavigationDestination(route: route, navigate: { path.append($0) })
            }
        }
    }
}

#if os(macOS)
private let worldMapMinimumZoomDistance: CLLocationDistance = 2_500_000

private struct ArtistMacWorldMap: View {
    let artistCountsByCountryCode: [String: Int]
    let loadedMap: LoadedWorldCountryMap?
    let selectedCountryCode: String?
    let showsGlobe: Bool
    let onCountrySelected: (String) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var mapScope
    @State private var visibleCamera: MapCamera?
    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(
            centerCoordinate: CLLocationCoordinate2D(latitude: 18, longitude: 8), distance: 44_000_000,
            heading: 0, pitch: 48))

    private var cameraBounds: MapCameraBounds {
        MapCameraBounds(minimumDistance: worldMapMinimumZoomDistance)
    }

    var body: some View {
        let style = MacWorldMapStyle(
            colorScheme: colorScheme, maximumArtistCount: artistCountsByCountryCode.values.max() ?? 1)

        MapReader { proxy in
            Map(
                position: $cameraPosition, bounds: cameraBounds,
                interactionModes: showsGlobe ? [.pan, .zoom, .pitch] : [.pan, .zoom], scope: mapScope
            ) {
                if let loadedMap {
                    ForEach(loadedMap.overlays, id: \.polygon) { overlay in
                        let count = artistCountsByCountryCode[overlay.code] ?? 0
                        let isSelected = overlay.code == selectedCountryCode
                        MapPolygon(overlay.polygon).foregroundStyle(style.fillColor(for: count))
                            .stroke(
                                isSelected ? Color.primary : Color(nsColor: style.strokeColor),
                                lineWidth: isSelected ? 1.8 : 0.75)
                    }
                }
            }
            .mapStyle(
                .hybrid(
                    elevation: showsGlobe ? .realistic : .flat, pointsOfInterest: .excludingAll,
                    showsTraffic: false)
            )
            .mapControls { MapScaleView() }.mapScope(mapScope)
            .onMapCameraChange(frequency: .onEnd) { context in visibleCamera = context.camera }
            .simultaneousGesture(
                SpatialTapGesture().onEnded { value in selectCountry(at: value.location, using: proxy) })
        }
        .onChange(of: showsGlobe) { _, _ in updateProjectionCamera() }
        .accessibilityRepresentation {
            VStack {
                ForEach(worldMapAccessibilityLabels(artistCountsByCountryCode), id: \.code) { country in
                    Button { onCountrySelected(country.code) } label: { Text(country.label) }
                        .accessibilityAddTraits(country.code == selectedCountryCode ? .isSelected : [])
                }
            }
            .disabled(loadedMap == nil)
        }
    }

    private func updateProjectionCamera() {
        let camera = visibleCamera ?? cameraPosition.camera
        withAnimation {
            if var camera {
                camera.pitch = showsGlobe ? 48 : 0
                if showsGlobe { camera.distance = max(camera.distance, 44_000_000) }
                cameraPosition = .camera(camera)
            }
        }
    }

    private func selectCountry(at point: CGPoint, using proxy: MapProxy) {
        guard let coordinate = proxy.convert(point, from: .local),
            let code = loadedMap?.countryCode(at: MKMapPoint(coordinate), among: artistCountsByCountryCode)
        else { return }
        onCountrySelected(code)
    }
}

@MainActor private struct MacWorldMapStyle {
    let colorScheme: ColorScheme
    let maximumArtistCount: Int

    var strokeColor: NSColor {
        NSColor(
            red: colorScheme == .dark ? 0.06 : 0.14, green: colorScheme == .dark ? 0.07 : 0.15,
            blue: colorScheme == .dark ? 0.09 : 0.18, alpha: 1)
    }

    private var accentColor: NSColor {
        NSColor(
            red: colorScheme == .dark ? 0.847 : 0.596, green: colorScheme == .dark ? 0.498 : 0.184,
            blue: colorScheme == .dark ? 0.820 : 0.576, alpha: 1)
    }

    private var neutralColor: NSColor { NSColor(red: 0.192, green: 0.204, blue: 0.231, alpha: 0.82) }

    func fillColor(for count: Int) -> Color {
        let land = neutralColor
        guard count > 0 else { return Color(nsColor: land) }

        let strength = log(Double(count) + 1) / log(Double(maximumArtistCount) + 1)
        let amount = CGFloat(0.18 + strength * 0.82)
        let accent = accentColor
        return Color(nsColor: NSColor(
            red: land.redComponent + (accent.redComponent - land.redComponent) * amount,
            green: land.greenComponent + (accent.greenComponent - land.greenComponent) * amount,
            blue: land.blueComponent + (accent.blueComponent - land.blueComponent) * amount, alpha: 0.78))
    }
}
#endif

func worldMapAccessibilityLabels(_ counts: [String: Int]) -> [(code: String, label: String)] {
    counts.map { (code: $0.key, name: localizedCountryName(forRegionCode: $0.key), count: $0.value) }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        .map { country in
            let key = country.count == 1
                ? "artists.map.accessibility.artist_count.one" : "artists.map.accessibility.artist_count.other"
            let count = String(format: NSLocalizedString(key, comment: ""), locale: .current, country.count)
            return (country.code, "\(country.name), \(count)")
        }
}

struct CountryOverlay {
    let code: String
    let polygon: MKPolygon
    let path: CGPath

    init(code: String, polygon: MKPolygon) {
        self.code = code
        self.polygon = polygon
        let path = CGMutablePath()
        for ring in [polygon] + (polygon.interiorPolygons ?? []) where ring.pointCount > 0 {
            let points = ring.points()
            path.move(to: CGPoint(x: points[0].x, y: points[0].y))
            for index in 1..<ring.pointCount {
                path.addLine(to: CGPoint(x: points[index].x, y: points[index].y))
            }
            path.closeSubpath()
        }
        self.path = path.copy() ?? path
    }
}

struct LoadedWorldCountryMap: @unchecked Sendable {
    let overlays: [CountryOverlay]
    private let codes: [ObjectIdentifier: String]

    init(overlays: [CountryOverlay]) {
        self.overlays = overlays
        var codes: [ObjectIdentifier: String] = [:]
        for overlay in overlays { codes[ObjectIdentifier(overlay.polygon)] = overlay.code }
        self.codes = codes
    }

    func code(for polygon: MKPolygon) -> String? { codes[ObjectIdentifier(polygon)] }

    func countryCode(at point: MKMapPoint, among artistCounts: [String: Int]) -> String? {
        let location = CGPoint(x: point.x, y: point.y)
        return overlays.last {
            artistCounts[$0.code] != nil && $0.path.contains(location, using: .evenOdd)
        }?.code
    }

    func previewPath(for code: String, size: CGSize, inset: CGFloat) -> Path? {
        let country = overlays.filter { $0.code == code }
        guard let first = country.first else { return nil }
        let bounds = country.dropFirst().reduce(first.polygon.boundingMapRect) {
            $0.union($1.polygon.boundingMapRect)
        }
        guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else { return nil }
        let frame = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
        let scale = min(frame.width / bounds.width, frame.height / bounds.height)
        let transform = CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: frame.midX - bounds.midX * scale, ty: frame.midY - bounds.midY * scale)
        let path = CGMutablePath()
        for overlay in country { path.addPath(overlay.path, transform: transform) }
        return Path(path)
    }

    func focusCoordinate(for countryCode: String) -> CLLocationCoordinate2D? {
        // Focus the main landmass rather than the bounds of distant overseas islands.
        let polygons = overlays.lazy.filter { $0.code == countryCode }.map(\.polygon)
        func approximateArea(_ polygon: MKPolygon) -> Double {
            let rect = polygon.boundingMapRect
            let metersPerPoint = MKMetersPerMapPointAtLatitude(polygon.coordinate.latitude)
            return rect.width * rect.height * metersPerPoint * metersPerPoint
        }
        return polygons.max { approximateArea($0) < approximateArea($1) }?.coordinate
    }
}

@MainActor final class GeoJSONCountryOverlayLoader: ObservableObject {
    static let worldMapShared = GeoJSONCountryOverlayLoader(resourceNames: ["world_countries"])
    static let detailPreviewShared = GeoJSONCountryOverlayLoader(resourceNames: [
        "world_countries_detail", "world_countries"
    ])

    @Published private(set) var loadedMap: LoadedWorldCountryMap? = nil
    @Published private(set) var isLoading = false
    @Published private(set) var hasFailed = false
    private let resourceNames: [String]

    private init(resourceNames: [String]) { self.resourceNames = resourceNames }

    func loadIfNeeded() {
        if loadedMap != nil || isLoading { return }

        isLoading = true
        hasFailed = false

        Task {
            do {
                let resourceNames = self.resourceNames
                let loadedMap =
                    try await Task.detached(priority: .userInitiated) {
                        try WorldCountryOverlayStore.buildLoadedMap(resourceNames: resourceNames)
                    }
                    .value

                guard !Task.isCancelled else { return }

                self.loadedMap = loadedMap
                self.isLoading = false
            } catch {
                guard !Task.isCancelled else { return }

                self.hasFailed = true
                self.isLoading = false
            }
        }
    }
}

enum WorldCountryOverlayStore {

    static func buildLoadedMap(resourceNames: [String]) throws -> LoadedWorldCountryMap {
        guard let url = geoJSONURL(resourceNames: resourceNames) else {
            throw WorldCountryOverlayStoreError.resourceMissing
        }

        let data = try Data(contentsOf: url)
        let decoder = MKGeoJSONDecoder()
        let objects = try decoder.decode(data)

        var overlays: [CountryOverlay] = []
        for case let feature as MKGeoJSONFeature in objects {
            guard let code = countryCode(for: feature) else { continue }
            for geometry in feature.geometry {
                if let polygon = geometry as? MKPolygon {
                    overlays.append(CountryOverlay(code: code, polygon: polygon))
                } else if let multi = geometry as? MKMultiPolygon {
                    overlays.append(contentsOf: multi.polygons.map { CountryOverlay(code: code, polygon: $0) })
                }
            }
        }
        return LoadedWorldCountryMap(overlays: overlays)
    }

    private static func geoJSONURL(resourceNames: [String]) -> URL? {
        for resourceName in resourceNames {
            if let url = Bundle.main.url(forResource: resourceName, withExtension: "geojson") { return url }
        }

        return nil
    }

    private static func countryCode(for feature: MKGeoJSONFeature) -> String? {
        guard let properties = feature.properties,
            let rawObject = try? JSONSerialization.jsonObject(with: properties),
            let json = rawObject as? [String: Any]
        else { return nil }

        let codeCandidates = ["ISO_A3_EH", "ISO_A3", "ADM0_A3", "WB_A3", "BRK_A3"]
        guard let code = firstStringValue(in: json, keys: codeCandidates) else { return nil }
        return parseArtistCountryCodes(code).first ?? code
    }

    private static func firstStringValue(in json: [String: Any], keys: [String]) -> String? {
        for key in keys {
            guard let value = json[key] as? String, !value.isEmpty, value != "-99" else { continue }

            return value
        }

        return nil
    }
}

private enum WorldCountryOverlayStoreError: Error { case resourceMissing }
