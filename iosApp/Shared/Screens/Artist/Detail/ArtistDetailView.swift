import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ArtistDetailView: View {
    @EnvironmentObject private var dataStore: DataStore
    private struct PresentedBrowserURL: Identifiable {
        let id = UUID()
        let url: URL
    }

    let artist: Artist
    let highlightedEventId: Int?
    let scrollToHighlightedEvent: Bool
    let navigate: ((AppNavigationRoute) -> Void)?

    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.festivalData) private var festivalData
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.locale) private var locale
    @EnvironmentObject private var settings: UserSettings
    @EnvironmentObject var profile: FestivalProfileStore

    @State private var isShowingNoteEditor = false
    @State private var isEditAlertShown = false
    @State private var noteDraft = ArtistNoteDraft(noteText: nil)
    @State private var presentedBrowserURL: PresentedBrowserURL?
    @State private var collisionDestination: AppNavigationRoute?
    @State private var isArtistTitleVisible = true
    @StateObject private var playback = ArtistDetailPlaybackSession()

    init(
        artist: Artist,
        highlightedEventId: Int?,
        scrollToHighlightedEvent: Bool = false,
        navigate: ((AppNavigationRoute) -> Void)? = nil
    ) {
        self.artist = artist
        self.highlightedEventId = highlightedEventId
        self.scrollToHighlightedEvent = scrollToHighlightedEvent
        self.navigate = navigate
    }

    var artistEvents: [Event] {
        festivalData.programDetails.artistEvents(id: artist.artistID)
    }

    var artistNote: String? {
        profile.noteText(for: artist)
    }

    private var horizontalContentMargin: CGFloat {
        horizontalSizeClass == .regular
            ? 24
            : 16
    }

    private var usesEdgeToEdgeHero: Bool {
        isPhone
            && horizontalSizeClass == .compact
            && verticalSizeClass == .regular
            && !dynamicTypeSize.isAccessibilitySize
    }

    private var isPhone: Bool {
        #if canImport(UIKit)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        false
        #endif
    }

    private var navigationBarBackgroundVisibility: Visibility {
        usesEdgeToEdgeHero && isArtistTitleVisible ? .hidden : .automatic
    }

    private func presentNoteEditor() {
        guard profile.userDataPolicy.artistNotes == .editable, artist.isMetadataAvailable else { return }
        noteDraft = ArtistNoteDraft(noteText: artistNote)
        isEditAlertShown = false
        isShowingNoteEditor = true
    }

    private func requestNoteEditorDismissal() {
        if noteDraft.hasChanges {
            isEditAlertShown = true
        } else {
            isShowingNoteEditor = false
        }
    }

    private func saveNote() {
        if noteDraft.hasChanges {
            profile.setArtistNote(for: artist, note: noteDraft.text)
        }
        isShowingNoteEditor = false
    }

    private func discardNoteChanges() {
        isEditAlertShown = false
        isShowingNoteEditor = false
    }

    private var artistTheme: ArtistDetailTheme {
        .fallback(for: systemColorScheme)
    }

    private var onCountrySelected: ((String) -> Void)? {
        guard let navigate else {
            return nil
        }
        return { countryCode in
            navigate(.artistCountry(code: countryCode))
        }
    }

    private func navigateToCollision(_ route: AppNavigationRoute) {
        if let navigate {
            navigate(route)
        } else {
            collisionDestination = route
        }
    }

    private func scrollTargetID(in events: [Event]) -> Int? {
        guard scrollToHighlightedEvent else { return nil }
        return events.first(where: { $0.id == highlightedEventId })?.id
    }

    private func screenData(events: [Event], similarArtists: [Artist]) -> ArtistDetailScreenData {
        ArtistDetailScreenData(title: artist.formattedName,
            summary: artistDetailSummary(artist, isEnabled: settings.aiSummaryEnabled, locale: locale),
            note: artistNote, noteAccess: profile.userDataPolicy.artistNotes == .editable ? .editable : .readOnly,
            isMetadataAvailable: artist.isMetadataAvailable,
            countries: localizedArtistCountries(rawValue: artist.countries, countryCodes: artist.countryCodes,
                locale: locale).map { .init(name: $0.name, code: $0.countryCode) },
            description: artist.formattedDescription, hasEvents: !events.isEmpty,
            hasVideo: artist.videoUrl.flatMap(extractYouTubeVideoID(from:)) != nil,
            hasSimilarArtists: !similarArtists.isEmpty, profileAccessibilityIdentifier: "artist-profile-\(artist.id)")
    }

    private var similarArtists: [Artist] {
        festivalData.programDetails.similarArtists(id: artist.artistID, limit: 5)
    }

    var body: some View {
        let events = artistEvents
        let similarArtists = similarArtists
        ArtistDetailScreenContent(data: screenData(events: events, similarArtists: similarArtists), usesEdgeToEdgeHero: usesEdgeToEdgeHero,
            allowsColumns: isPhone && verticalSizeClass == .compact, horizontalMargin: horizontalContentMargin,
            isTitleVisible: isArtistTitleVisible, scrollRequestID: highlightedEventId, scrollTargetID: scrollTargetID(in: events),
            onTitleVisibilityChange: { isArtistTitleVisible = $0 }, onCountrySelected: onCountrySelected,
            onEditNote: presentNoteEditor) { presentation in
            ArtistDetailImageView(artist: artist, presentation: presentation)
        } rating: { reservesSpace in
            ArtistRatingPopoverButton(artist: artist, reservesSpaceForFriendRatings: reservesSpace)
        } links: { spacing in
            ArtistDetailLinksView(artist: artist, topPadding: spacing, previewPlayer: playback.player) { url in
                presentedBrowserURL = PresentedBrowserURL(url: url)
            }
        } events: { margin in
            ArtistEventsBlock(artistEvents: events, highlightedEventId: highlightedEventId,
                navigate: navigateToCollision, horizontalHighlightBleed: margin)
        } video: {
            if let url = artist.videoUrl, let id = extractYouTubeVideoID(from: url) {
                ArtistYouTubeVideoView(videoID: id, videoURL: url)
            }
        } similarArtists: {
            ArtistSimilarArtistsBlock(artists: similarArtists)
        }
        #if os(iOS)
            .modifier(FriendArtistRatingsPresentationModifier(artistName: artist.formattedName))
        #endif
            .environment(\.artistDetailTheme, artistTheme)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(
                "artist-detail-\(artist.id)-theme-ready"
            )
            .background(artistTheme.pageBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(isArtistTitleVisible ? "" : artist.formattedName)
            .navigationDestination(
                isPresented: Binding {
                    collisionDestination != nil
                } set: { isPresented in
                    if !isPresented {
                        collisionDestination = nil
                    }
                }
            ) {
                if let collisionDestination {
                    AppNavigationDestination(route: collisionDestination)
                }
            }
            .toolbarBackgroundVisibility(
                navigationBarBackgroundVisibility,
                for: .navigationBar
            )
        #if os(iOS)
            .modifier(ArtistHeroStatusBarStyle(isVisible: usesEdgeToEdgeHero && isArtistTitleVisible))
        #endif
            .toolbar {
                if let url = dataStore.adapter.services.publicLinks.value?.url(for: .artist(artist.id)) {
                    ToolbarItem(placement: .primaryAction) {
                        FestivalShareButton(url: url, subject: artist.formattedName, title: "artist.share")
                            .accessibilityIdentifier("artist-share")
                    }
                }
            }
            .sheet(isPresented: $isShowingNoteEditor) {
                ArtistNoteEditorView(
                    noteText: $noteDraft.text,
                    onCancel: requestNoteEditorDismissal,
                    onSave: saveNote
                )
                .modifier(NoteDismissalConfirmation(
                    hasChanges: noteDraft.hasChanges, isPresented: $isEditAlertShown,
                    discard: discardNoteChanges))
            }
            .onReceive(profile.objectWillChange) {
                if isShowingNoteEditor {
                    noteDraft.receiveSavedNote(profile.state.notes[String(artist.id)])
                }
            }
            .sheet(item: $presentedBrowserURL) { destination in
                InAppSafariView(url: destination.url)
                    .ignoresSafeArea()
            }
            #if os(iOS)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase != .active {
                    playback.player.pause()
                }
            }
            #else
            // Keep the overload available on macOS 12.
            .onChange(of: scenePhase) { newPhase in
                if newPhase != .active {
                    playback.player.pause()
                }
            }
            #endif
            .onDisappear {
                playback.player.stop()
            }
    }
}

#if os(iOS)
private struct ArtistHeroStatusBarStyle: ViewModifier {
    let isVisible: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 27.0, *) {
            content.toolbarColorScheme(isVisible ? .dark : nil, for: .navigationBar, .statusBar)
        } else {
            content.toolbarColorScheme(isVisible ? .dark : nil, for: .navigationBar)
        }
    }
}
#endif

struct ArtistNoteDraft: Equatable {
    private(set) var originalText: String
    var text: String

    init(noteText: String?) {
        originalText = noteText ?? ""
        text = originalText
    }

    var hasChanges: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            != originalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    mutating func receiveSavedNote(_ note: String?) {
        guard !hasChanges else { return }
        self = ArtistNoteDraft(noteText: note)
    }
}

private struct NoteDismissalConfirmation: ViewModifier {
    let hasChanges: Bool
    @Binding var isPresented: Bool
    let discard: () -> Void

    func body(content: Content) -> some View {
        Group {
            #if os(iOS)
            if #available(iOS 27.0, *) {
                content.dismissalConfirmationDialog("artist.note.cancel.alert.title", shouldPresent: hasChanges) {
                    actions
                } message: {
                    Text("artist.note.cancel.alert.message")
                }
            } else {
                content.interactiveDismissDisabled(hasChanges)
                    .background {
                        if hasChanges {
                            NoteDismissAttempt { isPresented = true }
                        }
                    }
            }
            #else
            content.interactiveDismissDisabled(hasChanges)
            #endif
        }
        .alert("artist.note.cancel.alert.title", isPresented: $isPresented) {
            actions
        } message: {
            Text("artist.note.cancel.alert.message")
        }
    }

    @ViewBuilder private var actions: some View {
        Button("artist.note.discard", role: .destructive, action: discard)
        Button("artist.note.continue", role: .cancel) {}
    }
}

#if os(iOS)
// Before iOS 27 SwiftUI can block a swipe but does not report the attempt.
private struct NoteDismissAttempt: UIViewControllerRepresentable {
    let onAttempt: () -> Void

    func makeUIViewController(context: Context) -> Observer { Observer() }
    func updateUIViewController(_ controller: Observer, context: Context) {
        controller.onAttempt = onAttempt
        controller.attach()
    }
    static func dismantleUIViewController(_ controller: Observer, coordinator: ()) {
        controller.detach()
    }

    final class Observer: UIViewController, UIAdaptivePresentationControllerDelegate {
        var onAttempt: (() -> Void)?
        private weak var sheet: UIPresentationController?
        private weak var original: UIAdaptivePresentationControllerDelegate?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            attach()
        }

        func attach() {
            var host = parent
            while let parent = host?.parent { host = parent }
            guard let presentation = host?.presentationController,
                  presentation.delegate !== self else { return }
            sheet = presentation
            original = presentation.delegate
            presentation.delegate = self
        }

        func detach() {
            if sheet?.delegate === self { sheet?.delegate = original }
        }

        func presentationControllerShouldDismiss(_ presentationController: UIPresentationController) -> Bool {
            false
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            onAttempt?()
        }
    }
}
#endif

private var confirmationButtonRole: ButtonRole? {
    if #available(iOS 26.0, *) {
        .confirm
    } else {
        nil
    }
}

private struct ArtistNoteEditorView: View {
    @Binding var noteText: String
    let onCancel: () -> Void
    let onSave: () -> Void

    @EnvironmentObject private var profileSync: FestivalProfileSyncStore

    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var isEditorFocused: Bool

    private var noteFont: Font {
        .custom(
            "PatrickHand-Regular",
            size: 20,
            relativeTo: .body
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if profileSync.shouldWarnBeforeEditing {
                    Label("artist.note.sync-warning", systemImage: "exclamationmark.icloud")
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.background)
                        .accessibilityIdentifier("artist-note-sync-warning")
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $noteText)
                        .font(noteFont)
                        .scrollContentBackground(.hidden)
                        .focused($isEditorFocused)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)

                    if noteText.isEmpty {
                        Text("artist.note.placeholder")
                            .font(noteFont)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }
            }
            .background { sheetBackground }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("artist.edit-note.headline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel, action: onCancel) {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Text("artist.note.cancel"))
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(
                        role: confirmationButtonRole,
                        action: saveEditing
                    ) {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("artist.note.save"))
                }
            }
        }
        .task {
            isEditorFocused = true
        }
    }

    private var sheetBackground: some View {
        ZStack {
            if colorScheme == .dark {
                Color(red: 0.31, green: 0.28, blue: 0.16)
            } else {
                Color(red: 1.00, green: 0.96, blue: 0.72)
            }

            Image(decorative: "artist-note-paper-texture")
                .resizable(resizingMode: .tile)
                .blendMode(.multiply)
                .opacity(colorScheme == .dark ? 0.30 : 0.52)
        }
        .ignoresSafeArea()
    }

    private func saveEditing() {
        isEditorFocused = false
        onSave()
    }
}

#if DEBUG
struct ArtistDetailView_Previews: PreviewProvider {
    @MainActor
    static var previews: some View {
        NavigationStack {
            ArtistDetailView(
                artist: PreviewMockData.featuredArtist,
                highlightedEventId: PreviewMockData.highlightedArtistEventID
            )
        }
        .previewMockEnvironment(suiteName: "ArtistDetailViewPreviewProfile")
    }
}
#endif

/// Retains the player for the screen lifetime without forwarding its frequent progress publications.
@MainActor
private final class ArtistDetailPlaybackSession: ObservableObject {
    let player = AppleMusicPreviewPlayer()
}
