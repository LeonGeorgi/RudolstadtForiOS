import SwiftUI

struct NewsArticleContent<Subtitle: View, Article: View, Videos: View, Artists: View, Stages: View>: View {
    let id: Int
    let title: String
    let timestamp: String
    var showsNavigation = true
    let subtitle: Subtitle?
    let article: Article?
    let videos: Videos?
    let artists: Artists?
    let stages: Stages?

    var body: some View {
        if showsNavigation {
            content
                .navigationTitle(title)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("").accessibilityHidden(true)
                    }
                }
        } else {
            content
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.title)
                    .bold()
                Text(timestamp)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 5)

                Divider()

                if let subtitle {
                    subtitle.padding(.bottom, 5)
                }
                if let article { article }

                if let videos {
                    VStack(alignment: .leading, spacing: 14) {
                        videos
                    }
                    .padding(.top, 12)
                }

                if artists != nil || stages != nil {
                    Divider().padding(.vertical, 8)

                    if let artists {
                        Text("news.featured_artists")
                            .font(.headline)
                            .padding(.bottom, 4)
                        artists
                    }

                    if let stages {
                        Text("news.featured_stages")
                            .font(.headline)
                            .padding(.top, artists == nil ? 0 : 8)
                            .padding(.bottom, 2)
                        stages
                    }
                }
            }
            .padding()
        }
        .accessibilityIdentifier("news-detail-\(id)")
    }
}

struct NewsArticleArtistRow<Artwork: View>: View {
    let title: String
    let countryAndFlags: String?
    let tags: String?
    @ViewBuilder let artwork: () -> Artwork

    var body: some View {
        FestivalListRow(hasThirdLine: countryAndFlags != nil && tags != nil) {
            artwork()
        } content: {
            FestivalListRowTitle(title)

            if let countryAndFlags {
                Label {
                    Text(countryAndFlags)
                } icon: {
                    Image(systemName: "globe.europe.africa")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
                .lineLimit(1)
            }

            if let tags {
                Label {
                    Text(tags).lineLimit(2)
                } icon: {
                    Image(systemName: "sparkles.2")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
    }
}
