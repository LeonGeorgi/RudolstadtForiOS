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

    @State private var mentions = ProgramMentionResult(artists: [], places: [])
    @State private var loadedYouTubeVideoID: String?

    private var normalizedNewsText: String {
        normalizeForNewsMentionMatch(
            [newsItem.formattedShortDescription, newsItem.formattedLongDescription, newsItem.formattedContent]
                .joined(separator: "\n"))
    }

    private var mentionTaskKey: String {
        "\(newsItem.id)-\(festivalData.artists.count)-\(festivalData.stages.count)"
    }

    private func youtubePreviews(in texts: [String]) -> [(id: String, url: URL)] {
        var seen = Set<String>()
        return detectedURLs(in: texts)
            .compactMap { url in
                guard let id = extractYouTubeVideoID(from: url), seen.insert(id).inserted else { return nil }
                return (id, url)
            }
    }

    var body: some View {
        let article = NewsTextSection.article(
            subtitle: collapseExcessiveBlankLines(newsItem.formattedLongDescription),
            body: collapseExcessiveBlankLines(newsItem.formattedContent),
            artists: mentions.artists, stages: mentions.places)
        let videos = youtubePreviews(in: [
            newsItem.formattedShortDescription, article.subtitle.string, article.body.string
        ])
        let artistLinks =
            mentions.artists.isEmpty
            ? nil : ForEach(mentions.artists) { artist in artistPreviewLink(for: artist).padding(.bottom, 4) }
        let stageLinks =
            mentions.places.isEmpty
            ? nil
            : ForEach(mentions.places) { stage in
                NavigationLink(value: AppNavigationRoute.stage(id: stage.id, highlightedEventId: nil)) {
                    Text(stage.localizedName)
                }
                .padding(.bottom, 2)
            }

        NewsArticle(
            id: newsItem.id, title: newsItem.formattedShortDescription,
            timestamp: "\(newsItem.dateAsString) \(newsItem.timeAsString)", artists: artistLinks,
            stages: stageLinks
        ) {
            if !article.subtitle.string.isEmpty {
                NewsTextView(text: article.subtitle, isSubtitle: true, navigate: navigate)
                    .padding(.bottom, 5)
            }
            if !article.body.string.isEmpty {
                NewsTextView(text: article.body, isSubtitle: false, navigate: navigate)
            }
            if !videos.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(videos, id: \.id) { video in
                        YouTubeVideoView(
                            videoID: video.id, videoURL: video.url, cornerRadius: 22,
                            isPlayerLoaded: loadedYouTubeVideoID == video.id,
                            loadPlayer: { loadedYouTubeVideoID = video.id }
                        )
                        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                    }
                }
                .padding(.top, 12)
            }
        }
        .onAppear { settings.markNewsAsRead(newsItem) }
        .task(id: mentionTaskKey) {
            let result = ProgramMentions.shared.find(
                normalizedText: normalizedNewsText, artists: festivalData.artists,
                places: festivalData.stages,
                normalizedArtistName: { normalizeForNewsMentionMatch($0.formattedName) },
                normalizedPlaceName: { normalizeForNewsMentionMatch($0.localizedName) })
            if !Task.isCancelled { mentions = result }
        }
    }

    @ViewBuilder private func artistPreviewLink(for artist: Artist) -> some View {
        NavigationLink(value: AppNavigationRoute.artist(id: artist.id, highlightedEventId: nil)) {
            NewsArticleArtistRow(
                title: artist.formattedName, countryAndFlags: artistCountryAndFlags(artist),
                tags: artistTagsText(artist)
            ) { ArtistListRowImage(artist: artist) }
        }
        .buttonStyle(.plain)
    }

    private func artistCountryAndFlags(_ artist: Artist) -> String? {
        let country = artist.countries.trimmingCharacters(in: .whitespacesAndNewlines)
        let flags = artist.flagSymbols.joined(separator: "")
        let value = [country, flags].filter { !$0.isEmpty }.joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func artistTagsText(_ artist: Artist) -> String? {
        let tags = (artist.keywordLabels() ?? []).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !tags.isEmpty else { return nil }
        return Array(tags.prefix(3)).joined(separator: " • ")
    }

    private func collapseExcessiveBlankLines(_ text: String) -> String {
        text.replacingOccurrences(of: "(\\n\\s*){3,}", with: "\n\n", options: .regularExpression)
    }
}

struct NewsItemDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NewsItemDetailView(newsItem: .example).environmentObject(UserSettings())
            .environmentObject(DataStore())
    }
}
