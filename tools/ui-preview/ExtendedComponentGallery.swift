import SwiftUI

/// Fixed display states for the second component batch; no playback, network or app stores.
@MainActor
enum ExtendedComponentGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let mode = dark ? "dark" : "light"
        return [
            page("recommendations-cards", "Recommendation cards · widths, names and activity", 760, 900, dark) {
                recommendations(tile: false, dark: dark)
            },
            page("recommendations-tiles", "Recommendation tiles · artwork and missing image colors", 760, 860, dark) {
                recommendations(tile: true, dark: dark)
            },
            page("profiles-groups", "Rating groups · overlap and overflow count", 700, 440, dark) {
                ratingGroups(dark: dark)
            },
            page("profiles-saved-groups", "Saved concerts · all group styles", 800, 420, dark) {
                savedGroups(dark: dark)
            },
            page("profiles-adaptive", "Mixed activity · limited space and overflow", 720, 420, dark) {
                adaptiveGroups(dark: dark)
            },
            page("ratings-palette", "Rating palette · none, positive and alternative ratings", 940, 440, dark) {
                palettes(compact: false)
            },
            page("ratings-palette-positive", "Rating palette · one, two and three hearts", 940, 440, dark) {
                palettes(compact: false, values: [1, 2, 3])
            },
            page("ratings-palette-compact", "Rating palette · compact height", 800, 300, dark) {
                palettes(compact: true)
            },
            page("ratings-palette-accessibility", "Rating palette · accessibility layout", 400, 620, dark,
                 typeSize: .accessibility2) { palette(rating: -1, compact: false) },
            page("ratings-palette-readonly", "Rating · read-only without palette", 640, 260, dark) {
                HStack(spacing: 32) {
                    ForEach([1, 2, 3, -1], id: \.self) { rating in
                        RatingTriggerControlLabel(rating: rating, positiveIcon: "heart.fill",
                            alternativeIcon: rating < 0 ? "questionmark.circle.fill" : nil)
                    }
                }
                caption("Schreibgeschützt: Die App zeigt nur die gesetzte Bewertung, ohne Menü. Ohne Bewertung bleibt sie leer.")
            },
            page("plan-sequence", "Personal plan · continuous timeline", 760, 630, dark) {
                planSequence(dark: dark)
            },
            page("plan-states", "Personal plan · recommendations, conflicts and long text", 760, 500, dark) {
                planStates(dark: dark)
            },
            page("lists-profiles", "Profile rows · names, hints and widths", 760, 520, dark) { profileRows },
            page("lists-locations", "Location rows · codes, hints and missing information", 760, 560, dark) { locationRows },
            page("lists-details-accessibility", "Profile and location rows · accessibility layout", 520, 400, dark,
                 typeSize: .accessibility2) {
                ProfileListRowContent(badge: ProfileBadgeData(displayName: "Alexandra mit einem langen Profilnamen",
                    initials: "AL", fillColor: .purple), subtitle: "3 Konzerte gemerkt · 8 Bewertungen")
                LocationListRowContent(title: "Konzertbühne Heinepark", note: "Ein längerer Hinweis mit zusätzlichen Informationen zum Veranstaltungsort.") {
                    StageNumberBadge(code: "12", systemImage: "mappin", backgroundColor: .teal, size: 34)
                }
            },
            page("plan-accessibility", "Personal plan · accessibility without thumbnails", 760, 630, dark,
                 typeSize: .accessibility2) { planSequence(dark: dark) },
            page("media-audio-accessibility", "Audio preview · accessibility sizes", 760, 380, dark,
                 typeSize: .accessibility2) { audio },
            page("media-audio", "Audio preview · ready, playing, paused and progress", 760, 340, dark) { audio },
            page("media-video", "Video · thumbnail, missing image and unavailable", 760, 580, dark) { video },
        ].map {
            ComponentGalleryPage(name: $0.name + "-" + mode, title: $0.title + " · " + mode,
                                 size: $0.size, content: $0.content)
        }
    }

    private static func page<Content: View>(
        _ name: String, _ title: String, _ width: CGFloat, _ height: CGFloat, _ dark: Bool,
        typeSize: DynamicTypeSize = .large, @ViewBuilder content: () -> Content
    ) -> ComponentGalleryPage {
        AppComponentGallery.page(name, title, width, height, dark, typeSize: typeSize, content: content)
    }

    private static func caption(_ value: String) -> some View {
        Text(value).font(.caption).foregroundStyle(.secondary)
    }

    private static func entries(_ count: Int) -> [ProfileActivityEntry] {
        let colors: [Color] = [.pink, .teal, .indigo, .orange, .purple, .blue, .green]
        let names = ["Maya", "Sam Schneider", "友", "Tom", "Anna", "Alex", "Jo"]
        return (0..<count).map { index in
            ProfileActivityEntry(id: "example-\(index)",
                badge: ProfileBadgeData(displayName: names[index % names.count],
                    initials: ["MA", "SS", "友", "TM", "AN", "AL", "JO"][index % 7],
                    fillColor: colors[index % colors.count]),
                activity: index.isMultiple(of: 3) ? .savedEvent
                    : .rating(value: index.isMultiple(of: 2) ? 3 : 1, iconName: "heart.fill"))
        }
    }

    private static func activityRow(_ count: Int, dark: Bool) -> some View {
        AdaptiveProfileActivityRow(contributions: entries(count), backgroundColor: dark ? .black : .white,
                                  accessibilityText: "Beispielaktivitäten")
    }

    private static func artwork(_ index: Int) -> some View {
        // Palettes are fixed display inputs. UIKit image sampling remains in the app and its tests.
        RecommendationArtwork(upperColors: index == 2 ? nil : [.orange, .brown, .indigo],
                              lowerColors: index == 2 ? nil : [.brown, .indigo]) {
            if index == 1 {
                LinearGradient(colors: [.indigo, .pink, .orange], startPoint: .top, endPoint: .bottom)
            } else {
                ArtistPlaceholderImage(fullImage: true)
            }
        }
    }

    private static func recommendations(tile: Bool, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 30) {
            ForEach(0..<2) { row in
                HStack(alignment: .top, spacing: 24) {
                    ForEach([160, 230, 280], id: \.self) { width in
                        let index = width == 160 ? 0 : width == 230 ? 1 : 2
                        let title = row == 0 ? "Marla Moya" : "La Vespa Cougourdon Ourchestra mit Gästen"
                        VStack(alignment: .leading, spacing: 10) {
                            caption("\(width) pt · \(row == 0 ? 1 : 7) Aktivitäten")
                            if tile {
                                RecommendationTile(title: title) { artwork(index) } activity: {
                                    activityRow(row == 0 ? 1 : 7, dark: dark)
                                }
                            } else {
                                RecommendationCard(title: title) { artwork(index) } activity: {
                                    activityRow(row == 0 ? 1 : 7, dark: dark)
                                }
                            }
                        }.frame(width: CGFloat(width))
                    }
                }
            }
            caption("Bilder: App-Platzhalter / synthetisches Farbmotiv / neutrale Fläche ohne vorbereitete Farben")
        }
    }

    private static func ratingGroups(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 36) {
            ForEach(ProfileBadgeStyle.allCases, id: \.self) { style in
                HStack(spacing: 28) {
                    caption(String(describing: style)).frame(width: 100, alignment: .leading)
                    ForEach([0, 1, 3, 7], id: \.self) { count in
                        VStack(spacing: 18) {
                            ProfileRatingGroup(entries: Array(entries(count).enumerated().map { index, entry in
                                ProfileActivityEntry(id: entry.id, badge: entry.badge,
                                    activity: .rating(value: index == 2 ? -1 : index % 3 + 1,
                                        iconName: index == 2 ? "questionmark.circle.fill" : "heart.fill"))
                            }.prefix(3)), remainingCount: max(0, count - 3),
                                style: style, backgroundColor: dark ? .black : .white,
                                detailBackgroundColor: .gray.opacity(0.15))
                                .frame(width: 100, height: 36)
                            caption("\(count) Freunde")
                        }
                    }
                }
            }
        }
    }

    private static func savedGroups(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(SavedProfileBadgeGroup.Style.allCases, id: \.self) { style in
                HStack(spacing: 24) {
                    caption(String(describing: style)).frame(width: 120, alignment: .leading)
                    ForEach([0, 1, 2, 7], id: \.self) { count in
                        VStack(spacing: 14) {
                            SavedProfileBadgeGroup(eventID: 42, entries: entries(count),
                                backgroundColor: dark ? .black : .white, accessibilityText: "Gemerkte Konzerte",
                                style: style).frame(width: 120, height: 30)
                            caption("\(count) Freunde")
                        }
                    }
                }
            }
        }
    }

    private static func adaptiveGroups(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach([44, 76, 120, 200, 320], id: \.self) { width in
                HStack(spacing: 24) {
                    caption("\(width) pt · 7 Aktivitäten").frame(width: 170, alignment: .leading)
                    activityRow(7, dark: dark).frame(width: CGFloat(width))
                        .padding(12).background(Color.indigo.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    private static func palette(rating: Int, compact: Bool) -> some View {
        let options = [
            ("hand.thumbsdown.fill", "Nicht für mich"), ("questionmark.circle.fill", "Noch unklar"),
            ("exclamationmark.triangle.fill", "Achtung"),
            ("clock.arrow.trianglehead.counterclockwise.rotate.90", "Später anhören"),
            ("zzz", "Schlafen"), ("moon.zzz.fill", "Nachtruhe")
        ].map { RatingMarkerOption(iconName: $0.0, label: $0.1) }
        return RatingPaletteContent(rating: rating, selectedIcon: rating < 0 ? "questionmark.circle.fill" : nil,
            positiveIcon: "heart.fill", accentColor: .rudolstadt, title: "Bewertung", resetLabel: "Zurücksetzen",
            markersTitle: "Andere Markierung", alternativeOptions: options,
            positiveLabel: { "\($0) Herzen" }, currentValueLabel: "Beispielbewertung", compact: compact,
            reset: {}, setRating: { _ in }, setMarker: { _ in })
    }

    private static func palettes(compact: Bool, values: [Int] = [0, 2, -1]) -> some View {
        HStack(alignment: .top, spacing: 24) {
            ForEach(values, id: \.self) { value in
                VStack(alignment: .leading, spacing: 12) {
                    caption(value == 0 ? "Ohne Bewertung" : value > 0 ? "\(value) Herzen" : "Alternative Markierung")
                    palette(rating: value, compact: compact)
                }
            }
        }
    }

    private static func concert(_ title: String, stage: String, saved: Bool) -> some View {
        PlanConcertContent(title: title, stage: stage, isSaved: saved, accent: .rudolstadt,
                           suggestionLabel: Text("Vorschlag")) { ArtistPlaceholderImage() }
            .padding(.trailing, PlanTimelineLayout.trailingControlSize - PlanTimelineLayout.trailingControlOffset)
            .overlay(alignment: .trailing) {
                EventSavedControlLabel(isSaved: saved).offset(x: PlanTimelineLayout.trailingControlOffset)
            }
            .modifier(PlanRecommendationOutline(isSaved: saved, accent: .rudolstadt))
    }

    private static func timelineRow<Content: View>(
        _ time: String? = nil, marker: PlanTimelineMarker = .none, concert: Bool = false,
        pause: Bool = false, dark: Bool, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        PlanTimelineRow(time: time, marker: marker, backgroundColor: dark ? .black : .white,
                        timeWidth: 48, isConcert: concert, isPause: pause, content: content)
    }

    private static func walking(_ title: String) -> some View {
        PlanWalkContent(walkingTime: title) {
            PlanRouteIcon(systemImage: "arrow.triangle.turn.up.right.diamond", accent: .rudolstadt,
                          backgroundColor: .gray.opacity(0.15))
        }
    }

    private static func planSequence(dark: Bool) -> some View {
        VStack(spacing: 0) {
            timelineRow("17:00", marker: .concert(conflict: false, recommended: false), concert: true, dark: dark) {
                concert("Marla Moya", stage: "Schulplatz", saved: true)
            }
            timelineRow(dark: dark) { Color.clear.frame(height: 8) }
            timelineRow("18:00", marker: .walk, dark: dark) { walking("8–12 Min. zu Fuß") }
            timelineRow(dark: dark) { Color.clear.frame(height: 8) }
            timelineRow("18:15", marker: .concert(conflict: false, recommended: true), concert: true, dark: dark) {
                concert("Makatumbe", stage: "Theaterplatz", saved: false)
            }
            timelineRow(pause: true, dark: dark) {
                Text("Freie Zeit").font(.footnote).foregroundStyle(.secondary).padding(.leading, 4).frame(height: 32)
            }
            timelineRow("19:00", marker: .walk, dark: dark) { walking("Gehzeit unbekannt") }
            timelineRow("19:15", marker: .concert(conflict: true, recommended: false), concert: true, dark: dark) {
                concert("La Vespa Cougourdon Ourchestra", stage: "Große Bühne Markt", saved: true)
            }
        }.frame(width: 660)
    }

    private static func planStates(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            caption("Schmal · Vorschlag")
            timelineRow("20:00", marker: .concert(conflict: false, recommended: true), concert: true, dark: dark) {
                concert("Thüringer Folkloretanzensemble", stage: "Große Bühne Markt", saved: false)
            }.frame(width: 320)
            caption("Konflikt · rot hervorgehobene Zeit")
            timelineRow("20:15", marker: .concert(conflict: true, recommended: false), concert: true, dark: dark) {
                concert("Ein sehr langer Künstlername mit Gästen", stage: "Konzertbühne Heinepark", saved: true)
            }.frame(width: 480)
            caption("Fußweg · lange Beschreibung")
            timelineRow("21:00", marker: .walk, dark: dark) {
                walking("12–18 Min. von der Stadtkirche zur Konzertbühne Heinepark")
            }.frame(width: 480)
        }
    }

    private static var profileRows: some View {
        HStack(alignment: .top, spacing: 28) {
            ForEach([260, 400], id: \.self) { width in
                VStack(alignment: .leading, spacing: 30) {
                    caption("\(width) pt")
                    ForEach(0..<3) { index in
                        ProfileListRowContent(badge: entries(3)[index].badge,
                            subtitle: ["", "3 Konzerte gemerkt · 8 Bewertungen", "Ein längerer Hinweis zur Festivalfreigabe"][index])
                    }
                }.frame(width: CGFloat(width))
            }
        }
    }

    private static var locationRows: some View {
        HStack(alignment: .top, spacing: 28) {
            ForEach([260, 400], id: \.self) { width in
                VStack(alignment: .leading, spacing: 30) {
                    caption("\(width) pt")
                    ForEach(0..<3) { index in
                        LocationListRowContent(title: ["Große Bühne Markt", "Konzertbühne Heinepark", "Tourist-Information"][index],
                            note: index == 2 ? "Anlaufstelle für Fragen zum Festival. Ein längerer Hinweis mit mehreren Zeilen." : nil) {
                            StageNumberBadge(code: index == 2 ? nil : String(index + 1), systemImage: "info.circle",
                                             backgroundColor: .teal, size: 34)
                        }
                    }
                }.frame(width: CGFloat(width))
            }
        }
    }

    private static var audio: some View {
        VStack(alignment: .leading, spacing: 30) {
            ForEach(0..<3) { row in
                HStack(spacing: 24) {
                    caption(["Bereit", "Spielt", "Pausiert"][row]).frame(width: 100, alignment: .leading)
                    ForEach([0.0, 0.4, 1.0], id: \.self) { progress in
                        AudioPreviewControlLabel(isPlaying: row == 1, isLoading: false, progress: progress, accentColor: .rudolstadt)
                    }
                }
            }
            caption("0 / 40 / 100 % · Der native animierte Ladeindikator bleibt ein iOS-Prüffall.")
        }
    }

    private static var video: some View {
        HStack(alignment: .top, spacing: 24) {
            ForEach(0..<2) { column in
                VStack(alignment: .leading, spacing: 24) {
                    caption(column == 0 ? "Mit Bild · 280 pt" : "Ohne Bild · 380 pt")
                    VideoPreviewFrame(backgroundColor: .gray.opacity(0.12), borderColor: .gray.opacity(0.3)) {
                        VideoPreviewLabel(title: Text("Video laden")) {
                            if column == 0 { ArtistPlaceholderImage(fullImage: true) }
                            else { VideoPreviewPlaceholder(backgroundColor: .gray.opacity(0.12)) }
                        }
                    }
                    caption("Nicht verfügbar")
                    VideoPreviewFrame(backgroundColor: .gray.opacity(0.12), borderColor: .gray.opacity(0.3)) {
                        VideoUnavailableContent(message: Text("Dieses Video ist momentan nicht verfügbar."),
                                                actionLabel: Text("Auf YouTube öffnen"), openExternal: {})
                    }
                }.frame(width: column == 0 ? 280 : 380)
            }
        }
    }
}
