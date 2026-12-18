import CoreGraphics
import Foundation
import RudolstadtCore
import SwiftUI
import Testing

@testable import Rudolstadt

struct ScheduleTimelineZoomTests {
    @Test
    func presetsStayWithinGestureLimits() {
        for preset in ScheduleTimelineZoomPreset.allCases {
            #expect(preset.heightPerHour >= ScheduleTimelineZoom.minimumHeightPerHour)
            #expect(preset.heightPerHour <= ScheduleTimelineZoom.maximumHeightPerHour)
            #expect(preset.columnWidth >= ScheduleTimelineZoom.minimumColumnWidth)
            #expect(preset.columnWidth <= ScheduleTimelineZoom.maximumColumnWidth)
        }
    }

    @Test
    func overviewPresetUsesBothGestureMinimums() {
        let preset = ScheduleTimelineZoomPreset.overview
        #expect(preset.heightPerHour == ScheduleTimelineZoom.minimumHeightPerHour)
        #expect(preset.columnWidth == ScheduleTimelineZoom.minimumColumnWidth)
    }

    @Test
    func standardPresetRestoresBothAxesAfterIndependentPinchZoom() {
        let preset = ScheduleTimelineZoomPreset.standard
        #expect(preset.heightPerHour == ScheduleTimelineZoom.defaultHeightPerHour)
        #expect(preset.columnWidth == ScheduleTimelineZoom.defaultColumnWidth)
        #expect(preset.matches(heightPerHour: 60, columnWidth: 71))
        #expect(!preset.matches(heightPerHour: 60, columnWidth: 105))
        #expect(!preset.matches(heightPerHour: 90, columnWidth: 70))
    }

    @Test
    func zoomKeepsAnchorAtSameViewportPosition() {
        let session = makeSession()

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(vertical: 1.5),
            anchorViewportPoint: CGPoint(x: 100, y: 250)
        )

        #expect(update.heightPerHour == 90)
        #expect(update.columnWidth == 70)
        #expect(update.contentOffset.x == 120)
        #expect(abs(update.contentOffset.y - 542.5) < 0.001)
    }

    @Test
    func horizontalZoomKeepsStagePointAtSameViewportPosition() {
        let session = makeSession()

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(horizontal: 1.5),
            anchorViewportPoint: CGPoint(x: 100, y: 250)
        )

        #expect(update.heightPerHour == 60)
        #expect(update.columnWidth == 105)
        #expect(abs(update.contentOffset.x - 195) < 0.001)
        #expect(update.contentOffset.y == 300)
    }

    @Test
    func zoomTracksMovingTouchCentroidAsScrolling() {
        let session = makeSession()

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(vertical: 1.5),
            anchorViewportPoint: CGPoint(x: 80, y: 220)
        )

        #expect(update.contentOffset.x == 140)
        #expect(abs(update.contentOffset.y - 572.5) < 0.001)
    }

    @Test
    func twoFingerScrollingClampsAtHorizontalEdge() {
        let session = makeSession(
            contentOffset: CGPoint(x: 600, y: 300)
        )

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(),
            anchorViewportPoint: CGPoint(x: 50, y: 250)
        )

        #expect(update.contentOffset.x == 610)
    }

    @Test
    func zoomLimitsVerticalScale() {
        let session = makeSession()
        let anchorViewportPoint = CGPoint(x: 100, y: 250)

        #expect(
            session.update(
                for: ScheduleTimelineZoomMagnification(vertical: 0.1),
                anchorViewportPoint: anchorViewportPoint
            ).heightPerHour
                == ScheduleTimelineZoom.minimumHeightPerHour
        )
        #expect(
            session.update(
                for: ScheduleTimelineZoomMagnification(vertical: 3),
                anchorViewportPoint: anchorViewportPoint
            ).heightPerHour
                == ScheduleTimelineZoom.maximumHeightPerHour
        )
    }

    @Test
    func zoomLimitsHorizontalScale() {
        let session = makeSession()
        let anchorViewportPoint = CGPoint(x: 100, y: 250)

        #expect(
            session.update(
                for: ScheduleTimelineZoomMagnification(horizontal: 0.1),
                anchorViewportPoint: anchorViewportPoint
            ).columnWidth == ScheduleTimelineZoom.minimumColumnWidth
        )
        #expect(
            session.update(
                for: ScheduleTimelineZoomMagnification(horizontal: 3),
                anchorViewportPoint: anchorViewportPoint
            ).columnWidth == ScheduleTimelineZoom.maximumColumnWidth
        )
    }

    @Test
    func zoomClampsOffsetAtTopEdge() {
        let session = makeSession(
            contentOffset: CGPoint(x: 40, y: 0),
            anchorViewportY: 100
        )

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(vertical: 0.5),
            anchorViewportPoint: CGPoint(x: 100, y: 100)
        )

        #expect(update.contentOffset == CGPoint(x: 40, y: 0))
    }

    @Test
    func zoomClampsOffsetAtBottomEdge() {
        let session = makeSession(
            contentOffset: CGPoint(x: 40, y: 500),
            anchorViewportY: 600
        )

        let update = session.update(
            for: ScheduleTimelineZoomMagnification(vertical: 0.7),
            anchorViewportPoint: CGPoint(x: 100, y: 600)
        )

        #expect(update.contentOffset.x == 40)
        #expect(abs(update.contentOffset.y - 159.5) < 0.001)
    }

    @Test
    func zoomUpdateIgnoresSubpixelChanges() {
        let reference = ScheduleTimelineZoomUpdate(
            heightPerHour: 60,
            columnWidth: 70,
            contentOffset: CGPoint(x: 20, y: 200)
        )
        let update = ScheduleTimelineZoomUpdate(
            heightPerHour: 60.1,
            columnWidth: 70.1,
            contentOffset: CGPoint(x: 20.1, y: 200.4)
        )

        #expect(!update.isMeaningfullyDifferent(from: reference))
    }

    @Test
    func zoomUpdateAcceptsVisibleScaleOrOffsetChanges() {
        let reference = ScheduleTimelineZoomUpdate(
            heightPerHour: 60,
            columnWidth: 70,
            contentOffset: CGPoint(x: 20, y: 200)
        )
        let scaleUpdate = ScheduleTimelineZoomUpdate(
            heightPerHour: 60.25,
            columnWidth: reference.columnWidth,
            contentOffset: reference.contentOffset
        )
        let columnUpdate = ScheduleTimelineZoomUpdate(
            heightPerHour: reference.heightPerHour,
            columnWidth: 70.25,
            contentOffset: reference.contentOffset
        )
        let offsetUpdate = ScheduleTimelineZoomUpdate(
            heightPerHour: reference.heightPerHour,
            columnWidth: reference.columnWidth,
            contentOffset: CGPoint(x: 20, y: 200.5)
        )

        #expect(scaleUpdate.isMeaningfullyDifferent(from: reference))
        #expect(columnUpdate.isMeaningfullyDifferent(from: reference))
        #expect(offsetUpdate.isMeaningfullyDifferent(from: reference))
    }

    @Test
    func touchGeometryDerivesIndependentAxisMagnification() throws {
        let initial = try #require(
            ScheduleTimelineZoomTouchGeometry(
                firstTouch: CGPoint(x: 0, y: 0),
                secondTouch: CGPoint(x: 80, y: 60)
            )
        )
        let horizontalStretch = try #require(
            ScheduleTimelineZoomTouchGeometry(
                firstTouch: CGPoint(x: -10, y: 0),
                secondTouch: CGPoint(x: 90, y: 60)
            )
        )
        let verticalStretch = try #require(
            ScheduleTimelineZoomTouchGeometry(
                firstTouch: CGPoint(x: 0, y: -10),
                secondTouch: CGPoint(x: 80, y: 70)
            )
        )
        let translatedTouches = try #require(
            ScheduleTimelineZoomTouchGeometry(
                firstTouch: CGPoint(x: 20, y: 30),
                secondTouch: CGPoint(x: 100, y: 90)
            )
        )

        #expect(
            horizontalStretch.magnification(relativeTo: initial)
                == ScheduleTimelineZoomMagnification(
                    horizontal: 1.2
                )
        )
        #expect(
            verticalStretch.magnification(relativeTo: initial)
                == ScheduleTimelineZoomMagnification(
                    vertical: 1.2
                )
        )
        #expect(
            translatedTouches.magnification(relativeTo: initial)
                == ScheduleTimelineZoomMagnification()
        )
    }

    private func makeSession(
        contentOffset: CGPoint = CGPoint(x: 120, y: 300),
        anchorViewportY: CGFloat = 250
    ) -> ScheduleTimelineZoomSession {
        ScheduleTimelineZoomSession(
            baseHeightPerHour: 60,
            baseColumnWidth: 70,
            contentOffset: contentOffset,
            contentWidth: 1_000,
            containerSize: CGSize(width: 390, height: 700),
            anchorViewportPoint: CGPoint(x: 100, y: anchorViewportY),
            horizontalLayout: makeHorizontalLayout(),
            verticalLayout: ScheduleTimelineDayLayout(
                hours: (1_200 - 65) / 60.0, headerHeight: 65, viewportHeight: 700)
        )
    }

    private func makeHorizontalLayout() -> ScheduleTimelineHorizontalLayout {
        ScheduleTimelineHorizontalLayout(
            stageCount: 8,
            timeWidth: 55,
            columnSpacing: 5
        )
    }
}

struct ScheduleTimelineViewportTests {
    @Test
    func onlyColumnsIntersectingTheRenderRegionArePrepared() {
        let layout = ScheduleTimelineHorizontalLayout(stageCount: 8, timeWidth: 55, columnSpacing: 5)
        #expect(layout.visibleColumnIndices(in: nil, columnWidth: 70) == Array(0..<8))
        #expect(layout.visibleColumnIndices(
            in: CGRect(x: 130, y: 0, width: 155, height: 500), columnWidth: 70) == [1, 2])
        #expect(layout.visibleColumnIndices(
            in: CGRect(x: 0, y: 0, width: 60, height: 500), columnWidth: 70).isEmpty)
        #expect(layout.visibleColumnIndices(
            in: CGRect(x: 1000, y: 0, width: 300, height: 500), columnWidth: 70).isEmpty)
        #expect(layout.visibleColumnIndices(
            in: CGRect(x: 280, y: 0, width: 105, height: 500), columnWidth: 105) == [2])
    }

    @Test
    func keepsReserveOnEverySideOfTheViewport() {
        let viewport = CGRect(x: 100, y: 200, width: 300, height: 400)
        let bounds = ScheduleTimelineViewport.renderBounds(for: viewport, retaining: .null)
        #expect(bounds == CGRect(x: -50, y: 0, width: 600, height: 800))
    }

    @Test
    func smallScrollsReuseTheExistingCards() {
        let initial = CGRect(x: 100, y: 200, width: 300, height: 400)
        let bounds = ScheduleTimelineViewport.renderBounds(for: initial, retaining: .null)
        let scrolled = initial.offsetBy(dx: 100, dy: 150)
        #expect(ScheduleTimelineViewport.renderBounds(for: scrolled, retaining: bounds) == bounds)
    }

    @Test
    func scrollingOrResizingBeyondTheReservePreparesANewRegion() {
        let initial = CGRect(x: 100, y: 200, width: 300, height: 400)
        let bounds = ScheduleTimelineViewport.renderBounds(for: initial, retaining: .null)
        for viewport in [
            initial.offsetBy(dx: 151, dy: 0), initial.offsetBy(dx: 0, dy: -201),
            CGRect(x: 100, y: 200, width: 700, height: 800),
        ] {
            let updated = ScheduleTimelineViewport.renderBounds(for: viewport, retaining: bounds)
            #expect(updated != bounds)
            #expect(updated.contains(viewport))
        }
    }

    @Test
    func unknownViewportKeepsTheInitialFullLayoutAvailable() {
        #expect(ScheduleTimelineViewport.renderBounds(for: .zero, retaining: .null).isNull)
    }
}

struct ScheduleTimelineEventCellLayoutTests {
    @Test(arguments: [60, 90])
    func standardZoomShowsTagWithoutOverlappingNameOrStatus(minutes: Int) {
        let width = ScheduleTimelineZoom.defaultColumnWidth
        let height = CGFloat(minutes) / 60 * ScheduleTimelineZoom.defaultHeightPerHour - 2
        for hasRating in [false, true] {
            for hasFriends in [false, true] {
                let layout = ScheduleEventTileLayout(
                    width: width, height: height, hasRating: hasRating,
                    friendCount: hasFriends ? 1 : 0, hasTag: true)
                #expect(layout.showsTag)
                #expect(layout.titleMode != .hidden)
                #expect(layout.titleFontSize == 11.5)
                #expect(layout.tagFrame.maxY + 2 <= layout.titleFrame.minY)
                if hasRating {
                    #expect(!layout.tagFrame.intersects(layout.ratingFrame))
                    #expect(!layout.titleFrame.intersects(layout.ratingFrame))
                }
                if hasFriends {
                    #expect(!layout.tagFrame.intersects(layout.friendFrame))
                    #expect(!layout.titleFrame.intersects(layout.friendFrame))
                }
            }
        }
    }

    @Test
    func missingTagsAndTinyCardsDoNotReserveATagRow() {
        let plain = ScheduleEventTileLayout(width: 71, height: 58)
        #expect(!plain.showsTag)
        #expect(plain.titleFrame.minY == 2)
        #expect(!ScheduleEventTileLayout(width: 48, height: 58, hasTag: true).showsTag)
        #expect(!ScheduleEventTileLayout(width: 71, height: 53, hasTag: true).showsTag)
        #expect(!ScheduleEventTileLayout(width: 142, height: 18, hasTag: true).showsTag)
    }

    @Test
    func tinyCellsKeepStatusSignalsAndHideOnlyUnreadableText() {
        let heights: [CGFloat] = [5, 8, 12, 16, 18]
        let sizes: [CGFloat] = [4, 6, 8, 12, 12]
        for (height, size) in zip(heights, sizes) {
            let layout = ScheduleEventTileLayout(
                width: 48, height: height, hasRating: true, friendCount: 1)
            #expect(layout.indicatorSize == size)
            #expect(layout.titleMode == .hidden)
        }
        #expect(!ScheduleEventTileLayout(width: 48, height: 12).showsBadgeText)
        #expect(ScheduleEventTileLayout(width: 48, height: 16).showsBadgeText)
    }

    @Test
    func emptyFortyPointCellsUseTheirRoomForTwoFullSizeTitleLines() {
        let layout = ScheduleEventTileLayout(width: 48, height: 40)
        #expect(layout.titleMode == .stacked)
        #expect(layout.titleFontSize == 11.5)
        #expect(layout.titleLineLimit == 2)
        #expect(layout.titleFrame.width == 44)
    }

    @Test
    func emptyTallCellsDoNotKeepAnUnusedFooterOrTwoLineLimit() {
        let layout = ScheduleEventTileLayout(width: 48, height: 62)
        #expect(layout.titleFontSize == 11.5)
        #expect(layout.titleLineLimit > 2)
        #expect(layout.titleFrame.maxY > layout.ratingFrame.minY)
    }

    @Test
    func smallTextStaysReadableUntilTheMinimumSizeNoLongerFits() {
        let small = ScheduleEventTileLayout(width: 48, height: 12)
        let medium = ScheduleEventTileLayout(width: 48, height: 14)
        let regular = ScheduleEventTileLayout(width: 48, height: 18)
        #expect(small.titleMode != .hidden && small.titleFontSize == 8)
        #expect(medium.titleMode != .hidden && medium.titleFontSize == 9.5)
        #expect(regular.titleMode != .hidden && regular.titleFontSize == 11.5)
        #expect(ScheduleEventTileLayout(width: 48, height: 11.9).titleMode == .hidden)
    }

    @Test
    func onlyActualIconsReserveHorizontalSpace() {
        let empty = ScheduleEventTileLayout(width: 48, height: 18)
        let rating = ScheduleEventTileLayout(width: 48, height: 18, hasRating: true)
        let friend = ScheduleEventTileLayout(width: 48, height: 18, friendCount: 1)
        let both = ScheduleEventTileLayout(
            width: 48, height: 18, hasRating: true, friendCount: 1)
        #expect(empty.titleFrame.width > rating.titleFrame.width)
        #expect(rating.titleMode != .hidden && rating.titleFontSize == 9.5)
        #expect(friend.titleMode != .hidden && friend.titleFontSize == 9.5)
        #expect(rating.titleFrame.maxX > rating.friendFrame.minX)
        #expect(friend.titleFrame.minX < friend.ratingFrame.maxX)
        #expect(both.titleMode == .hidden)
    }

    @Test
    func narrowCardsWithBothIconsUseSmallerTextAboveTheirFooter() {
        let small = ScheduleEventTileLayout(
            width: 48, height: 36, hasRating: true, friendCount: 1)
        let regular = ScheduleEventTileLayout(
            width: 48, height: 40, hasRating: true, friendCount: 1)
        #expect(small.titleMode != .hidden && small.titleFontSize == 8)
        #expect(regular.titleMode != .hidden && regular.titleFontSize == 11.5)
    }

    @Test
    func tallRatedCardUsesFullWidthAboveTheRatingInsteadOfANarrowSideColumn() {
        for hasFriends in [false, true] {
            let layout = ScheduleEventTileLayout(
                width: 64, height: 76, hasRating: true, friendCount: hasFriends ? 1 : 0)
            #expect(layout.titleMode == .stacked)
            #expect(layout.titleFontSize == 11.5)
            #expect(layout.titleFrame.minX == 2)
            #expect(layout.titleFrame.width == 60)
            #expect(layout.titleFrame.maxY < layout.ratingFrame.minY)
        }
        let friendsOnly = ScheduleEventTileLayout(
            width: 64, height: 76, friendCount: 1)
        #expect(friendsOnly.titleMode == .stacked)
        #expect(friendsOnly.titleFrame.width == 60)
    }

    @Test(arguments: [48, 71, 142])
    func multipleBadgesFitBesideTheRatingAndKeepTheTitleClear(width: CGFloat) {
        for count in [2, 3, 20] {
            for height: CGFloat in [12, 18, 26, 36, 58, 88, 168] {
                let layout = ScheduleEventTileLayout(
                    width: width, height: height, hasRating: true, friendCount: count, hasTag: true)
                #expect(layout.visibleFriendCount >= 2)
                #expect(layout.visibleFriendCount <= count)
                if width >= 71 && count == 3 { #expect(layout.visibleFriendCount == 3) }
                #expect(layout.showsBadgeText == (height >= 16))
                #expect(layout.ratingFrame.maxX < layout.friendFrame.minX)
                #expect(layout.friendFrame.maxX <= width)
                if layout.titleMode != .hidden { #expect(!layout.titleFrame.intersects(layout.friendFrame)) }
            }
        }
    }

    @Test
    func statusAndPresentTitleStayInsideCellsForEveryIconCombination() {
        for hasRating in [false, true] {
            for hasFriends in [false, true] {
                for width in stride(from: CGFloat(48), through: 142, by: 2) {
                    for height in stride(from: CGFloat(0), through: 240, by: 0.5) {
                        let layout = ScheduleEventTileLayout(
                            width: width, height: height, hasRating: hasRating, friendCount: hasFriends ? 1 : 0)
                        for frame in [layout.ratingFrame, layout.friendFrame] {
                            #expect(frame.minX >= 0 && frame.maxX <= width)
                            #expect(frame.minY >= 0 && frame.maxY <= height)
                        }
                        #expect(layout.ratingFrame.maxX <= layout.friendFrame.minX)
                        if layout.titleMode != .hidden {
                            if hasRating { #expect(!layout.titleFrame.intersects(layout.ratingFrame)) }
                            if hasFriends { #expect(!layout.titleFrame.intersects(layout.friendFrame)) }
                            #expect(layout.titleFrame.minY >= 0 && layout.titleFrame.maxY <= height)
                            #expect(layout.titleFrame.minX >= 0 && layout.titleFrame.maxX <= width)
                            #expect(layout.titleFontSize >= 8 && layout.titleFontSize <= 11.5)
                        }
                    }
                }
            }
        }
    }
}

struct ScheduleTimelineEventCellDetailLevelTests {
    @Test
    func cardDetailsGrowAcrossFiveSemanticZoomLevels() {
        #expect(
            ScheduleEventTileDetailLevel(width: 70, height: 70)
                == .compact
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 54, height: 84)
                == .time
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 64, height: 104)
                == .origin
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 70, height: 148)
                == .discovery
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 128, height: 168)
                == .summary
        )
    }

    @Test
    func cardDetailsRequireBothHorizontalAndVerticalRoom() {
        #expect(
            ScheduleEventTileDetailLevel(width: 140, height: 83)
                == .compact
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 53, height: 240)
                == .compact
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 127, height: 240)
                == .discovery
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 140, height: 167)
                == .discovery
        )
    }

    @Test
    func tallNarrowCardsUseTheirVerticalRoomForDetails() {
        #expect(
            ScheduleEventTileDetailLevel(width: 72, height: 170)
                == .discovery
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 66, height: 130)
                == .origin
        )
        #expect(
            ScheduleEventTileDetailLevel(width: 58, height: 100)
                == .time
        )
    }
}

extension ScheduleTimelineZoomTests {
    @Test
    func singleDayZoomKeepsTheConcertUnderTheFingers() {
        let day = ScheduleTimelineDayLayout(hours: 10, headerHeight: 60, viewportHeight: 600)
        let session = ScheduleTimelineZoomSession(
            baseHeightPerHour: 60, baseColumnWidth: 70,
            contentOffset: CGPoint(x: 0, y: 50),
            contentWidth: 400,
            containerSize: CGSize(width: 400, height: 600),
            anchorViewportPoint: CGPoint(x: 100, y: 250),
            horizontalLayout: ScheduleTimelineHorizontalLayout(
                stageCount: 4, timeWidth: 55, columnSpacing: 5),
            verticalLayout: day)
        let update = session.update(
            for: .init(vertical: 1.5), anchorViewportPoint: CGPoint(x: 100, y: 250))
        #expect(update.contentOffset.y == 170)
        #expect(update.heightPerHour == 90)
    }
}

@MainActor
struct ScheduleTimelineEventPresentationTests {
    @Test(arguments: [42.0, 60, 120])
    func positionedCardsPreserveGapsDurationsAndColumnSpacing(heightPerHour: Double) throws {
        let stage = TestFixtures.stage(id: 1)
        let other = TestFixtures.event(
            id: 3, dayInJuly: 2, timeAsString: "16:07", stage: TestFixtures.stage(id: 2),
            artist: TestFixtures.artist(id: 3))
        let first = TestFixtures.event(
            id: 1, dayInJuly: 2, timeAsString: "17:07", stage: stage, artist: TestFixtures.artist(id: 1)
        ).replacing(resolvedDuration: EventDuration(minutes: 45, isEstimated: false))
        let second = TestFixtures.event(
            id: 2, dayInJuly: 2, timeAsString: "18:22", stage: stage, artist: TestFixtures.artist(id: 2)
        ).replacing(resolvedDuration: EventDuration(minutes: 120, isEstimated: false))
        let timeline = ProgramTimeline.shared.build(
            events: [second, other, first], zone: "Europe/Berlin", layout: .stacked,
            placePrecedes: { KotlinBoolean(bool: Stage.precedes($0, $1)) })
        let columns = timeline.nativeColumns(locale: Locale(identifier: "de_DE"), colorScheme: .light) {
            prepare($0)
        }
        let column = try #require(columns.first { $0.stage.id == stage.id })
        #expect(column.events.map(\.id) == [first.id, second.id])
        let firstPlacement = try #require(column.events.first)
        let secondPlacement = try #require(column.events.last)
        let layout = ScheduleTimelineHorizontalLayout(stageCount: 3, timeWidth: 55, columnSpacing: 5)
        func frame(_ event: ScheduleTimelinePositionedEvent) -> CGRect {
            event.frame(
                columnX: layout.columnX(2, width: 105), columnWidth: 105, heightPerHour: CGFloat(heightPerHour))
        }
        #expect(frame(firstPlacement) == CGRect(
            x: 280, y: 1.25 * heightPerHour, width: 105, height: 0.75 * heightPerHour))
        #expect(frame(secondPlacement) == CGRect(
            x: 280, y: 2.5 * heightPerHour, width: 105, height: 2 * heightPerHour))
    }

    @Test
    func preparesLocalizedLabelsAndKeepsKeywordOrder() {
        let details = ArtistDetails(
            descriptions: FestivalContent(texts: [:], html: false),
            thumbnailURL: nil, imageURL: nil, countryCodes: ["DEU", "DEU"], links: [],
            keywords: [
                "de": [" Tanz ", "Folk", "Folk", "Akustisch", "Weitere"],
                "en": ["Dance", "Folk"],
            ])
        let artist = TestFixtures.artist(id: 1).replacing(details: details)
        let event = makeEvent(artist: artist)
        let german = prepare(event, locale: "de_DE")
        let english = prepare(event, locale: "en_US")

        #expect(german.tileData.originText == "🇩🇪 Deutschland")
        #expect(english.tileData.originText == "🇩🇪 Germany")
        #expect(german.tileData.tagsText == "Tanz • Folk • Akustisch")
        #expect(english.tileData.tagsText == "Dance • Folk")
        #expect(german.tileData.tagText == "Werkstatt")
        #expect(english.tileData.tagText == "Workshop")
        #expect(german.accessibilityValue.contains("Werkstatt"))
        #expect(english.accessibilityValue.contains("Workshop"))
        #expect(german.tileData.timeText == "17:00")
    }

    @Test
    func newSourceAndProfileValuesReplacePresentationWithTheSameIDs() {
        let original = prepare(makeEvent(artist: TestFixtures.artist(id: 1, name: "Original")))
        let updated = prepare(
            makeEvent(artist: TestFixtures.artist(id: 1, name: "Updated")), saved: true, rating: 2)

        #expect(original.context.event.id == updated.context.event.id)
        #expect(original.tileData.artistName == "Original")
        #expect(updated.tileData.artistName == "Updated")
        #expect(!original.context.isSaved)
        #expect(updated.context.isSaved)
        #expect(updated.context.artistRating == 2)
        #expect(!original.tileData.isSaved)
        #expect(updated.tileData.isSaved)
        #expect(updated.tileData.rating == 2)
        #expect(original.tileData.backgroundColor != updated.tileData.backgroundColor)
    }

    @Test
    func savedCardsKeepContrastingTextInBothAppearances() {
        let event = makeEvent(artist: TestFixtures.artist(id: 1))
        let light = prepare(event, saved: true, scheme: .light)
        let dark = prepare(event, saved: true, scheme: .dark)
        #expect(light.tileData.foregroundColor == .white)
        #expect(dark.tileData.foregroundColor == .black)
        #expect(light.tileData.backgroundColor != dark.tileData.backgroundColor)
    }

    @Test
    func friendBadgesKeepIndividualInitialsColorsAndNamesForVoiceOver() {
        let event = makeEvent(artist: TestFixtures.artist(id: 1))
        let yuna = SharedFestivalProfile(
            id: "yuna", title: "Yuna", ownerName: "Yuna", badgeName: "Yuna", badgeHue: 345,
            festivalYear: DataStore.year, savedEventIDs: [event.id], artistPreferences: [])
        let sam = SharedFestivalProfile(
            id: "sam", title: "Sam", ownerName: "Sam", badgeName: "Sam", badgeHue: 165,
            festivalYear: DataStore.year, savedEventIDs: [event.id], artistPreferences: [])
        let empty = prepare(event)
        let single = prepare(event, friends: [yuna])
        let multiple = prepare(event, friends: [yuna, sam])

        #expect(empty.tileData.friendBadges.isEmpty)
        #expect(single.tileData.friendBadges.map(\.initials) == ["YU"])
        #expect(multiple.tileData.friendBadges.map(\.initials) == ["YU", "SA"])
        #expect(multiple.tileData.friendBadges.map(\.fillColor) == [
            yuna.badge.displayData.fillColor, sam.badge.displayData.fillColor,
        ])
        #expect(multiple.accessibilityValue.contains("Yuna"))
        #expect(multiple.accessibilityValue.contains("Sam"))
    }

    private func makeEvent(artist: Artist) -> Event {
        TestFixtures.event(
            id: 1, dayInJuly: 2, timeAsString: "17:00", stage: TestFixtures.stage(id: 1),
            artist: artist, tag: Tag(id: 99, germanName: "Werkstatt", englishName: "Workshop"))
    }

    private func prepare(
        _ event: Event, locale: String = "de_DE", saved: Bool = false, rating: Int = 0,
        scheme: ColorScheme = .light, friends: [SharedFestivalProfile] = []
    ) -> ScheduleTimelineEventPresentation {
        let locale = Locale(identifier: locale)
        let formatter = ListFormatter()
        formatter.locale = locale
        return ScheduleTimelineEventPresentation(
            context: EventContext(
                event: event, destination: .artist(for: event),
                isSaved: saved, artistRating: rating, artistIconName: nil,
                friendProfilesWhoSavedEvent: friends, artistNote: nil, isArtistSummaryEnabled: true),
            locale: locale, colorScheme: scheme, countryFormatter: formatter)
    }
}
