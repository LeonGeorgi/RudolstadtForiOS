import SwiftUI

/// Composes production components with fixed, local examples. No app stores or network.
@MainActor
enum AppComponentGallery {
    static func pages(dark: Bool) -> [ComponentGalleryPage] {
        let appearance = dark ? "dark" : "light"
        return [
            page("badges-time", "Time badges · known and unknown times", 660, 540, dark) { timeBadges },
            page("badges-stage", "Stage and location badges", 660, 610, dark) { stageBadges },
            page("profiles-avatars", "Profile avatars · names and sizes", 640, 400, dark) { avatars },
            page("profiles-activity", "Friend activity · all badge styles", 680, 550, dark) { activities(dark: dark) },
            page("profiles-overflow", "More friends · overflow count", 620, 250, dark) { overflow(dark: dark) },
            page("lists-artists", "List rows · narrow and wide", 780, 520, dark) { artistRows },
            page("lists-events", "Event rows", 720, 350, dark) { eventRows },
            page("lists-large-text", "Lists · accessibility layout", 480, 330, dark, typeSize: .accessibility2) { largeRows },
            page("artists-grid", "Artist grid · sizes and states", 650, 760, dark) { artistGrid(dark: dark) },
            page("images-states", "Image placeholders and loading states", 720, 340, dark) { imageStates },
            page("details-tags", "Tags · inline, on artwork and narrow", 720, 360, dark) { tags },
            page("details-notes", "Notes · empty, editable and read-only", 680, 500, dark) { notes },
            page("details-description", "Descriptions · widths and empty content", 760, 380, dark) { descriptions },
            page("details-hero", "Detail headers · scroll transition", 740, 320, dark) { heroes },
            page("news-rows", "News · read, unread and long text", 820, 560, dark) { newsRows },
            page("states-empty", "Empty states", 720, 350, dark) { emptyStates },
            page("sections-status", "Section links and status rows", 700, 400, dark) { statusRows },
            page("controls-saved", "Saved controls · states and alignment", 640, 250, dark) { savedControls },
        ].map { item in
            ComponentGalleryPage(name: item.name + "-" + appearance, title: item.title + " · " + appearance,
                                 size: item.size, content: item.content)
        }
    }

    static func page<Content: View>(
        _ name: String, _ title: String, _ width: CGFloat, _ height: CGFloat, _ dark: Bool,
        typeSize: DynamicTypeSize = .large, @ViewBuilder content: () -> Content
    ) -> ComponentGalleryPage {
        let view = VStack(alignment: .leading, spacing: 16) { content() }
            .padding(20)
            .frame(width: width, height: height, alignment: .topLeading)
            .background(dark ? Color.black : Color.white)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.dynamicTypeSize, typeSize)
        return ComponentGalleryPage(name: name, title: title, size: .init(width: width, height: height),
                                    content: AnyView(view))
    }

    private static func label(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
    }

    private static func profile(_ index: Int) -> ProfileBadgeData {
        let examples: [(String, String, Color)] = [
            ("Maya", "MA", Color(red: 0.85, green: 0.22, blue: 0.55)),
            ("Sam Schneider", "SS", Color(red: 0.24, green: 0.62, blue: 0.52)),
            ("友", "友", Color(red: 0.58, green: 0.65, blue: 0.18)),
        ]
        let item = examples[index % examples.count]
        return ProfileBadgeData(displayName: item.0, initials: item.1, fillColor: item.2)
    }

    private static var timeBadges: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(0..<5) { row in
                HStack(spacing: 24) {
                    label(["Normal", "Spät", "Langer Wochentag", "Zeit unbekannt", "Tag unbekannt"][row])
                        .frame(width: 140, alignment: .leading)
                    ForEach([32, 52, 76], id: \.self) { size in
                        TimeBadge(
                            weekday: row == 4 ? nil : row == 2 ? "Donnerstag" : "Fr",
                            time: row >= 3 ? nil : row == 1 ? "23:45" : "17:30",
                            accentColor: .rudolstadt, size: CGFloat(size),
                            headerColor: row == 1 ? .teal : nil)
                    }
                }
            }
        }
    }

    private static var stageBadges: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(0..<6) { row in
                HStack(spacing: 24) {
                    label(["Bühne 1", "Bühne 42", "Code A3", "Langer Code", "Ohne Nummer", "Kirche"][row])
                        .frame(width: 130, alignment: .leading)
                    ForEach([18, 30, 44, 64], id: \.self) { size in
                        StageNumberBadge(
                            code: row < 4 ? ["1", "42", "A3", "1234"][row] : nil,
                            systemImage: row == 5 ? "building.2.fill" : "mappin",
                            backgroundColor: row.isMultiple(of: 2) ? .teal : .pink,
                            size: CGFloat(size))
                    }
                }
                .frame(height: 76)
            }
        }
    }

    private static var avatars: some View {
        VStack(alignment: .leading, spacing: 30) {
            ForEach(0..<3) { index in
                HStack(spacing: 30) {
                    label(profile(index).displayName).frame(width: 140, alignment: .leading)
                    ForEach([16, 24, 42, 64], id: \.self) { diameter in
                        ProfileBadgeAvatar(data: profile(index), diameter: CGFloat(diameter))
                    }
                }
                .frame(height: 76)
            }
        }
    }

    private static func activities(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(ProfileBadgeStyle.allCases, id: \.self) { style in
                VStack(alignment: .leading, spacing: 16) {
                    label(String(describing: style))
                    HStack(spacing: 36) {
                        ForEach(0..<5) { index in
                            ProfileActivityBadge(
                                badge: profile(index), activity: activity(index), style: style,
                                backgroundColor: dark ? .black : .white)
                        }
                    }
                    HStack(spacing: 30) {
                        ForEach([16, 24, 42], id: \.self) { diameter in
                            ProfileActivityBadge(
                                badge: profile(0), activity: .savedEvent, style: style,
                                backgroundColor: dark ? .black : .white, diameter: CGFloat(diameter))
                        }
                        ProfileActivityBadge(
                            badge: profile(1), activity: .savedEvent, style: style,
                            backgroundColor: dark ? .black : .white, activityOpacity: 0)
                        label("16 / 24 / 42 pt · ohne Aktivitätspunkt")
                    }
                }
            }
        }
    }

    private static func activity(_ index: Int) -> ProfileActivityBadge.Activity {
        switch index {
        case 0: return .savedEvent
        case 1: return .rating(value: 1, iconName: "heart.fill")
        case 2: return .rating(value: 3, iconName: "heart.fill")
        case 3: return .rating(value: -1, iconName: "questionmark.circle.fill")
        default: return .rating(value: 2, iconName: "star.fill")
        }
    }

    private static func overflow(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(ProfileBadgeStyle.allCases, id: \.self) { style in
                HStack(spacing: 24) {
                    label(String(describing: style)).frame(width: 130, alignment: .leading)
                    ForEach([1, 2, 10, 99], id: \.self) { count in
                        ProfileOverflowBadge(count: count, style: style,
                            backgroundColor: dark ? .black : .white,
                            detailBackgroundColor: dark ? Color(white: 0.12) : Color(white: 0.94),
                            accessibilityText: "Weitere Freunde: \(count)")
                    }
                }
            }
        }
    }

    private static func listRow(_ index: Int) -> some View {
        FestivalListRow(hasThirdLine: index == 2) {
            ArtistPlaceholderImage()
                .frame(width: FestivalListRowStyle.imageWidth, height: FestivalListRowStyle.imageHeight)
                .clipShape(RoundedRectangle(cornerRadius: FestivalListRowStyle.imageCornerRadius))
        } content: {
            FestivalListRowTitle(["Marla Moya", "La Vespa Cougourdon Ourchestra", "Thüringer Folkloretanzensemble"][index])
            if index > 0 {
                Text("🇩🇪 Deutschland · 🇫🇷 Frankreich").font(.subheadline).foregroundStyle(.secondary)
            }
            if index == 2 {
                Text("Workshop").font(FestivalListRowStyle.tagFont).foregroundStyle(.secondary)
            }
        } accessories: {
            if index > 0 {
                ProfileBadgeAvatar(data: profile(0), diameter: 20)
                CompactRatingGlyph(rating: index, iconName: "heart.fill", color: .red, size: 13, spread: 4)
                    .frame(width: 21, height: 21)
            }
        }
    }

    private static var artistRows: some View {
        HStack(alignment: .top, spacing: 28) {
            ForEach([280, 400], id: \.self) { width in
                VStack(alignment: .leading, spacing: 28) {
                    label("\(width) pt")
                    ForEach(0..<3) { listRow($0) }
                }.frame(width: CGFloat(width))
            }
        }
    }

    private static var eventRows: some View {
        VStack(alignment: .leading, spacing: 30) {
            ForEach(0..<3) { index in
                FestivalListRow {
                    TimeBadge(weekday: "Fr", time: index == 2 ? nil : "18:30", accentColor: .rudolstadt)
                } content: {
                    FestivalListRowTitle(index == 0 ? "Makatumbe" : "La Vespa Cougourdon Ourchestra")
                    Text("Große Bühne Markt · Workshop").font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                } accessories: {
                    ProfileBadgeAvatar(data: profile(index), diameter: 20)
                    EventSavedControlLabel(isSaved: index > 0)
                }
            }
        }
    }

    private static var largeRows: some View {
        VStack(alignment: .leading, spacing: 36) {
            label("Dynamic Type: accessibility2")
            listRow(0)
            listRow(2)
        }.frame(width: 400)
    }

    private static func artistGrid(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(0..<2) { row in
                HStack(alignment: .top, spacing: 20) {
                    ForEach([110, 160, 230], id: \.self) { width in
                        VStack(alignment: .leading, spacing: 0) {
                            ArtistArtwork {
                                ArtistPlaceholderImage(fullImage: true)
                            } rating: {
                                if row > 0 {
                                    CompactRatingGlyph(rating: 3, iconName: "heart.fill", color: .red,
                                                       size: 17, spread: 5)
                                }
                            } friends: {
                                if row > 0 {
                                    ProfileActivityBadge(badge: profile(0), activity: .savedEvent, style: .capsule,
                                                         backgroundColor: dark ? .black : .white).padding(8)
                                }
                            }
                            ArtistGridCaption(title: row == 0 ? "Marla Moya" : "La Vespa Cougourdon Ourchestra",
                                              subtitle: row == 0 ? nil : "🇩🇪 Deutschland · 🇫🇷 Frankreich")
                            label("\(width) pt").padding(.top, 8)
                        }.frame(width: CGFloat(width))
                    }
                }
            }
        }
    }

    private static var imageStates: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack {
                ArtistPlaceholderImage().frame(width: 150, height: 160).clipped()
                label("Thumbnail")
            }
            VStack {
                ArtistPlaceholderImage(fullImage: true).frame(width: 150, height: 160).clipped()
                label("Vollbild")
            }
            VStack {
                RemoteImageLoadingSkeleton(loadingStyle: .quiet).frame(width: 150, height: 160)
                label("Ruhig")
            }
            VStack(alignment: .leading, spacing: 12) {
                label("Nativer Ladeindikator")
                Text("Der animierte System-Indikator wird von ImageRenderer nicht abgebildet. Auf iOS prüfen.")
                    .font(.caption).foregroundStyle(.secondary)
            }.frame(width: 160)
        }
        .frame(height: 210)
    }

    private static var tags: some View {
        VStack(alignment: .leading, spacing: 28) {
            DetailTags {
                DetailTag(title: "Workshop", systemImage: "pencil", appearance: .inline)
                DetailTag(title: "Tanz", systemImage: "figure.dance", appearance: .inline)
            }
            DetailTags {
                DetailTag(title: "Bühnenmusik", systemImage: "music.note", appearance: .inline)
                DetailTag(title: "Länder-Schwerpunkt", systemImage: "globe", appearance: .inline)
            }.frame(width: 180, alignment: .leading)
            HStack {
                DetailTag(title: "Workshop", systemImage: "pencil", appearance: .overImage)
                DetailTag(title: "Eröffnungsveranstaltung", systemImage: "sparkles", appearance: .overImage)
            }.padding(12).background(Color(white: 0.2))
        }
    }

    private static var notes: some View {
        HStack(alignment: .top, spacing: 44) {
            VStack(alignment: .leading, spacing: 20) {
                label("Leer / bearbeitbar")
                ArtistNoteBlock(note: nil, onEdit: {})
                ArtistNoteBlock(note: "Früh da sein!", onEdit: {})
            }
            VStack(alignment: .leading, spacing: 20) {
                label("Mehrzeilig / bearbeitbar")
                ArtistNoteBlock(note: "Erst das frühe Konzert hören, danach genug Zeit für den Weg zur nächsten Bühne lassen.", onEdit: {})
            }
            VStack(alignment: .leading, spacing: 20) {
                label("Schreibgeschützt")
                ArtistNoteBlock(note: "Das Folkloretanzensemble am Samstag noch einmal sehen. Gemeinsam mit Freunden hingehen und rechtzeitig einen Treffpunkt ausmachen.", isReadOnly: true, onEdit: {})
            }
        }
    }

    private static var descriptions: some View {
        HStack(alignment: .top, spacing: 32) {
            ForEach([260, 400], id: \.self) { width in
                VStack(alignment: .leading, spacing: 20) {
                    label("\(width) pt")
                    ArtistDescriptionBlock(description: "Neue Klänge zwischen Folk, Tanz und Improvisation. Die Gruppe verbindet vertraute Melodien mit überraschenden Begegnungen auf der Bühne.")
                    label("Kein Inhalt:")
                    ArtistDescriptionBlock(description: nil)
                }.frame(width: CGFloat(width))
            }
        }
    }

    private static var heroes: some View {
        HStack(alignment: .top, spacing: 20) {
            ForEach([0, 70, 160], id: \.self) { offset in
                VStack {
                    ArtistPlaceholderImage(fullImage: true)
                        .frame(width: 210, height: 220).clipped()
                        .overlay { DetailHeroScrim() }
                        .overlay(alignment: .bottomLeading) {
                            DetailHeroHeader(title: "Marla Moya", onTitleVisibilityChange: { _ in }) {
                                DetailTag(title: "Workshop", systemImage: "pencil", appearance: .overImage)
                            }
                            .modifier(DetailHeroIdentityFade(scrollOffset: CGFloat(offset), heroHeight: 220))
                            .padding(12)
                        }
                    label("Scroll: \(offset) pt")
                }
            }
        }
    }

    private static var newsRows: some View {
        HStack(alignment: .top, spacing: 28) {
            ForEach([300, 430], id: \.self) { width in
                VStack(alignment: .leading, spacing: 24) {
                    label("\(width) pt")
                    NewsRowContent(title: "Das Programm ist da", summary: "Neue Künstler, neue Bühnen und die ersten Empfehlungen für das Wochenende.", timestamp: "3. Juli 2026 17:30", isRead: false)
                    NewsRowContent(title: "Eine längere Meldung über Programmänderungen und zusätzliche Konzerte am Festivalwochenende", summary: "Dieser Eintrag wurde schon gelesen. Der Platz für den Ungelesen-Punkt bleibt erhalten.", timestamp: "4. Juli 2026 09:15", isRead: true)
                    NewsRowContent(title: "Kurze Nachricht", summary: "", timestamp: "5. Juli 2026 23:45", isRead: false)
                }.frame(width: CGFloat(width))
            }
        }
    }

    private static var emptyStates: some View {
        HStack(alignment: .top, spacing: 24) {
            ArtistOverviewEmptyMessage("Keine Künstler gefunden. Versuche einen anderen Suchbegriff.")
                .frame(width: 240, height: 210)
            ArtistOverviewEmptyMessage("Hier erscheinen deine Favoriten, sobald du Künstler bewertet hast.")
                .frame(width: 390, height: 210)
        }
    }

    private static var statusRows: some View {
        VStack(alignment: .leading, spacing: 12) {
            FriendSectionLinkLabel(title: Text("Gemeinsam unterwegs"))
            FriendSectionLinkLabel(title: Text("Künstler-Empfehlungen von deinen Freunden"))
            Divider()
            SyncStatusRow(title: "Programm", value: "Aktuell", valueColor: .green)
            SyncStatusRow(title: "Synchronisierung", value: "Wird übertragen …", valueColor: .orange)
            SyncStatusRow(title: "Letzte Aktualisierung", value: "Heute, 17:30")
            SyncStatusRow(title: "Langer Status", value: "Offline · lokale Änderungen werden später übertragen")
        }
    }

    private static var savedControls: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 32) {
                label("Zentriert").frame(width: 110, alignment: .leading)
                EventSavedControlLabel(isSaved: false)
                EventSavedControlLabel(isSaved: true)
                EventSavedControlLabel(isSaved: true, foregroundColor: .rudolstadt)
            }
            HStack(spacing: 32) {
                label("Rechts").frame(width: 110, alignment: .leading)
                EventSavedControlLabel(isSaved: false, symbolAlignment: .trailing)
                EventSavedControlLabel(isSaved: true, symbolAlignment: .trailing)
            }
        }
    }
}
