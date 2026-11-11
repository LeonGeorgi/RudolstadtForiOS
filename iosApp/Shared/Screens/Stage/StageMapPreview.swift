import MapKit
import SwiftUI
import UIKit

struct StageMapPreviewRequest: Hashable {
    private let latitude: Double
    private let longitude: Double
    private let width: CGFloat
    private let height: CGFloat
    private let scale: CGFloat
    private let isDark: Bool

    init?(stage: Stage, size: CGSize, scale: CGFloat, colorScheme: ColorScheme) {
        guard stage.hasLocation, size.width.isFinite, size.height.isFinite,
              size.width > 0, size.height > 0 else { return nil }
        latitude = stage.latitude
        longitude = stage.longitude
        width = ceil(size.width)
        height = ceil(size.height)
        self.scale = min(scale, 2)
        isDark = colorScheme == .dark
    }

    @MainActor
    func snapshotOptions() -> MKMapSnapshotter.Options {
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            latitudinalMeters: 900,
            longitudinalMeters: 900
        )
        options.size = CGSize(width: width, height: height)
        options.preferredConfiguration = FestivalMapStyle.standard.configuration
        options.traitCollection = UITraitCollection { traits in
            traits.userInterfaceStyle = isDark ? .dark : .light
            traits.displayScale = scale
        }
        return options
    }
}

struct StageMapPreview: View {
    static let attributionInset: CGFloat = 22

    let stage: Stage

    @Environment(\.festivalData) private var data
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme

    @State private var loaded: (request: StageMapPreviewRequest, snapshot: MKMapSnapshotter.Snapshot)?
    @State private var failedRequest: StageMapPreviewRequest?

    private final class CacheKey: NSObject {
        let request: StageMapPreviewRequest

        init(_ request: StageMapPreviewRequest) { self.request = request }

        override var hash: Int { request.hashValue }

        override func isEqual(_ object: Any?) -> Bool {
            (object as? CacheKey)?.request == request
        }
    }

    private static let cache: NSCache<CacheKey, MKMapSnapshotter.Snapshot> = {
        let cache = NSCache<CacheKey, MKMapSnapshotter.Snapshot>()
        cache.totalCostLimit = 12 * 1024 * 1024
        cache.countLimit = 4
        return cache
    }()

    var body: some View {
        GeometryReader { geometry in
            let selectedStage = data.stages.first { $0.id == stage.id } ?? stage
            let request = StageMapPreviewRequest(
                stage: selectedStage, size: geometry.size, scale: displayScale, colorScheme: colorScheme
            )

            ZStack {
                Rectangle().fill(.quaternary)
                if let loaded, loaded.request == request {
                    map(loaded.snapshot, size: geometry.size, selectedStage: selectedStage)
                } else if let request {
                    if failedRequest == request {
                        Image(systemName: "map")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    } else {
                        ProgressView()
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .task(id: request) {
                guard let request else { return }
                await load(request)
            }
        }
        .accessibilityHidden(true)
        .onDisappear {
            loaded = nil
            failedRequest = nil
        }
    }

    private func map(_ snapshot: MKMapSnapshotter.Snapshot, size: CGSize, selectedStage: Stage) -> some View {
        let pinSize: CGFloat = 22
        let pinBounds = CGRect(x: 0, y: 0, width: size.width, height: size.height - Self.attributionInset)
            .insetBy(dx: pinSize / 2, dy: pinSize / 2)
        let imageSize = snapshot.image.size
        func position(for place: Stage) -> CGPoint {
            let point = snapshot.point(for: CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude))
            return CGPoint(x: point.x * size.width / imageSize.width, y: point.y * size.height / imageSize.height)
        }

        return ZStack(alignment: .topLeading) {
            Image(uiImage: snapshot.image)
                .resizable()
                .frame(width: size.width, height: size.height)

            ForEach(data.stages.filter { $0.hasLocation && $0.id != selectedStage.id }) { place in
                let point = position(for: place)
                if pinBounds.contains(point) {
                    StageNumber(stage: place, size: pinSize)
                        .position(point)
                }
            }

            StageNumber(stage: selectedStage, size: 40)
                .position(position(for: selectedStage))
        }
        .frame(width: size.width, height: size.height)
    }

    private func load(_ request: StageMapPreviewRequest) async {
        guard !Task.isCancelled else { return }
        loaded = nil
        failedRequest = nil

        let key = CacheKey(request)
        if let snapshot = Self.cache.object(forKey: key) {
            loaded = (request, snapshot)
            return
        }

        let snapshotter = MKMapSnapshotter(options: request.snapshotOptions())
        do {
            let snapshot = try await withTaskCancellationHandler {
                try Task.checkCancellation()
                return try await snapshotter.start()
            } onCancel: {
                snapshotter.cancel()
            }
            guard !Task.isCancelled else { return }
            if let bitmap = snapshot.image.cgImage {
                let cost = bitmap.bytesPerRow * bitmap.height
                if cost <= Self.cache.totalCostLimit {
                    Self.cache.setObject(snapshot, forKey: key, cost: cost)
                }
            }
            loaded = (request, snapshot)
        } catch {
            if !Task.isCancelled { failedRequest = request }
        }
    }
}
