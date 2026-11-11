import MapKit
import SwiftUI
import Testing
@testable import Rudolstadt

@MainActor
struct StageMapPreviewRequestTests {
    private let size = CGSize(width: 390, height: 390)

    @Test
    func changedCoordinatesInvalidateThePreviewForTheSameStage() throws {
        let before = TestFixtures.stage(id: 35, latitude: 50.72, longitude: 11.34)
        let after = before.replacing(latitude: 50.73, longitude: 11.35)
        let original = try #require(StageMapPreviewRequest(stage: before, size: size, scale: 3, colorScheme: .light))
        let updated = try #require(StageMapPreviewRequest(stage: after, size: size, scale: 3, colorScheme: .light))

        #expect(before.id == after.id)
        #expect(original != updated)
        #expect(updated.snapshotOptions().region.center.latitude == after.latitude)
        #expect(updated.snapshotOptions().region.center.longitude == after.longitude)
    }

    @Test
    func snapshotUsesTheViewportAndCapsItsDisplayScale() throws {
        let stage = TestFixtures.stage(id: 35)
        let dark = try #require(StageMapPreviewRequest(stage: stage, size: size, scale: 3, colorScheme: .dark))
        let light = try #require(StageMapPreviewRequest(stage: stage, size: size, scale: 3, colorScheme: .light))
        let options = dark.snapshotOptions()

        #expect(dark != light)
        #expect(options.size == size)
        #expect(options.traitCollection.userInterfaceStyle == .dark)
        #expect(options.traitCollection.displayScale == 2)
        #expect(StageMapPreviewRequest(stage: .missing(id: 35), size: size, scale: 3, colorScheme: .light) == nil)
    }
}
