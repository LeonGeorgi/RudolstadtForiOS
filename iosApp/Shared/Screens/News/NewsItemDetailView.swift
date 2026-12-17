//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import RudolstadtCore
import SwiftUI

struct NewsItemDetailView: View {
    let newsItem: NewsItem
    var navigate: ((AppNavigationRoute) -> Void)? = nil

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject var settings: UserSettings

    @State private var mentionedArtists: [Artist] = []
    @State private var mentionedStages: [Stage] = []
    @State private var loadedYouTubeVideoID: String?

    private var normalizedNewsText: String {
        normalizeForNewsMentionMatch(
            [
                newsItem.formattedShortDescription,
                newsItem.formattedLongDescription,
                newsItem.formattedContent,
            ].joined(separator: "\n")
        )
    }

    private var mentionTaskKey: String {
        "\(newsItem.id)-\(festivalData.artists.count)-\(festivalData.stages.count)"
    }

    private var displayedLongDescription: String {
        collapseExcessiveBlankLines(newsItem.formattedLongDescription)
    }

    private var displayedContent: String {
        collapseExcessiveBlankLines(newsItem.formattedContent)
    }

    private var youtubePreviews: [YouTubePreview] {
        var seen = Set<String>()

        return detectedURLs(
            in: [
                newsItem.formattedShortDescription,
                displayedLongDescription,
                displayedContent,
            ]
        )
        .compactMap { url in
            guard
                let videoID = extractYouTubeVideoID(from: url),
                seen.insert(videoID).inserted
            else {
                return nil
            }

            return YouTubePreview(
                videoID: videoID,
                videoURL: url
            )
        }
    }

    var body: some View {
        let subtitle = displayedLongDescription
        let article = displayedContent
        let links = newsInlineMentions(
            texts: [subtitle, article], artists: mentionedArtists, stages: mentionedStages)
        let videos = youtubePreviews
        let videoCards = videos.isEmpty ? nil : ForEach(videos) { preview in
            YouTubePreviewCard(
                preview: preview,
                isPlayerLoaded: loadedYouTubeVideoID == preview.id
            ) {
                loadedYouTubeVideoID = preview.id
            }
        }
        let artistLinks = mentionedArtists.isEmpty ? nil : ForEach(mentionedArtists) { artist in
            artistPreviewLink(for: artist)
                .padding(.bottom, 4)
        }
        let stageLinks = mentionedStages.isEmpty ? nil : ForEach(mentionedStages) { stage in
            NavigationLink(
                value: AppNavigationRoute.stage(id: stage.id, highlightedEventId: nil)
            ) {
                Text(stage.localizedName)
            }
            .padding(.bottom, 2)
        }

        NewsArticleContent(
            id: newsItem.id,
            title: newsItem.formattedShortDescription,
            timestamp: "\(newsItem.dateAsString) \(newsItem.timeAsString)",
            subtitle: subtitle.isEmpty ? nil : NewsTextView(
                text: subtitle, mentions: links.filter { $0.textIndex == 0 },
                isSubtitle: true, onInternalLink: handleInlineLink),
            article: article.isEmpty ? nil : NewsTextView(
                text: article, mentions: links.filter { $0.textIndex == 1 },
                isSubtitle: false, onInternalLink: handleInlineLink),
            videos: videoCards, artists: artistLinks, stages: stageLinks
        )
        .onAppear {
            settings.markNewsAsRead(newsItem)
        }
        .task(id: mentionTaskKey) {
            await loadMentionsAsync()
        }
    }

    private func handleInlineLink(_ url: URL) -> Bool {
        if let artist = mentionedArtists.first(where: { inlineArtistLinkURL(for: $0) == url }) {
            navigate?(.artist(id: artist.id, highlightedEventId: nil))
            return true
        }
        if let stage = mentionedStages.first(where: { inlineStageLinkURL(for: $0) == url }) {
            navigate?(.stage(id: stage.id, highlightedEventId: nil))
            return true
        }
        return false
    }

    private func loadMentionsAsync() async {
        let normalizedText = normalizedNewsText

        let result = ProgramMentions.shared.find(
            normalizedText: normalizedText,
            artists: festivalData.artists,
            places: festivalData.stages,
            normalizedArtistName: { normalizeForNewsMentionMatch($0.formattedName) },
            normalizedPlaceName: { normalizeForNewsMentionMatch($0.localizedName) }
        )

        if Task.isCancelled {
            return
        }

        await MainActor.run {
            mentionedArtists = result.artists
            mentionedStages = result.places
        }
    }

    @ViewBuilder
    private func artistPreviewLink(for artist: Artist) -> some View {
        NavigationLink(
            value: AppNavigationRoute.artist(
                id: artist.id,
                highlightedEventId: nil
            )
        ) {
            NewsArticleArtistRow(title: artist.formattedName,
                countryAndFlags: artistCountryAndFlags(artist), tags: artistTagsText(artist)) {
                ArtistListRowImage(artist: artist)
            }
        }
        .buttonStyle(.plain)
    }

    private func artistCountryAndFlags(_ artist: Artist) -> String? {
        let country = artist.countries.trimmingCharacters(in: .whitespacesAndNewlines)
        let flags = artist.flagSymbols.joined(separator: "")
        let value = [country, flags]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func artistTagsText(_ artist: Artist) -> String? {
        let tags = (artist.keywordLabels() ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !tags.isEmpty else {
            return nil
        }
        return Array(tags.prefix(3)).joined(separator: " • ")
    }

    private func collapseExcessiveBlankLines(_ text: String) -> String {
        text.replacingOccurrences(
            of: "(\\n\\s*){3,}",
            with: "\n\n",
            options: .regularExpression
        )
    }
}

private struct YouTubePreview: Identifiable {
    let videoID: String
    let videoURL: URL

    var id: String {
        videoID
    }
}

private struct YouTubePreviewCard: View {
    let preview: YouTubePreview
    let isPlayerLoaded: Bool
    let loadPlayer: () -> Void

    var body: some View {
        YouTubeVideoView(
            videoID: preview.videoID,
            videoURL: preview.videoURL,
            cornerRadius: 22,
            isPlayerLoaded: isPlayerLoaded,
            loadPlayer: loadPlayer
        )
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }
}

struct NewsItemDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NewsItemDetailView(newsItem: .example)
            .environmentObject(UserSettings())
            .environmentObject(DataStore())
    }
}
