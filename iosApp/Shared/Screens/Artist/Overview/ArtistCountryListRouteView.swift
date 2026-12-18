import MapKit
import SwiftUI

struct ArtistCountryListRouteView: View {
    let countryCode: String
    var showsCountryPreview = true
    var onSelectArtist: ((AppNavigationRoute) -> Void)? = nil

    @Environment(\.festivalData) private var festivalData
    @EnvironmentObject private var settings: UserSettings
    @StateObject private var overlayLoader = GeoJSONCountryOverlayLoader.detailPreviewShared
    @Namespace private var imageTransitionNamespace
    @State private var layout: ArtistPresentationMode = .grid

    private var navigationTitleText: String { localizedCountryName(forRegionCode: countryCode) }

    private var countryArtists: [Artist] {
        festivalData.artists
            .filter { artist in !artist.hiddenFromArtistList && artist.countryCodes.contains(countryCode) }
            .sorted { first, second in normalizedArtistName(first.name) < normalizedArtistName(second.name) }
    }

    var body: some View {
        let artists = countryArtists

        let countText = String(
            format: NSLocalizedString(
                artists.count == 1
                    ? "artists.map.accessibility.artist_count.one"
                    : "artists.map.accessibility.artist_count.other", comment: ""), locale: Locale.current,
            artists.count)

        Group {
            if #available(iOS 26.0, macOS 11.0, *) {
                countryContent(artists).navigationSubtitle(countText)
            } else {
                VStack(spacing: 0) {
                    Text(countText).font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 8)
                    countryContent(artists)
                }
            }
        }
        .task { if showsCountryPreview { overlayLoader.loadIfNeeded() } }
        .navigationTitle("\(emojiFlag(forRegionCode: countryCode) ?? "") \(navigationTitleText)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { CountryArtistLayoutPicker(layout: $layout) } }
    }

    private func countryContent(_ artists: [Artist]) -> some View {
        Group {
            if artists.isEmpty {
                Text("artists.none-found").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if layout == .grid {
                ScrollView {
                    VStack(spacing: 16) {
                        countryPreview

                        ArtistGrid(density: settings.artistGridDensity) {
                            artistLinks(artists).buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, ArtistGridLayout.horizontalPadding).padding(.top, 12)
                    .padding(.bottom, 24)
                }
            } else {
                List {
                    if showsCountryPreview { countryPreview.listRowSeparator(.hidden) }

                    artistLinks(artists)
                }
                .listStyle(.plain)
            }
        }
    }

    private func artistLinks(_ artists: [Artist]) -> some View {
        ForEach(artists) { artist in
            ArtistOverviewLink(
                artist: artist, grid: layout == .grid, namespace: imageTransitionNamespace, onSelect: onSelectArtist)
                .accessibilityIdentifier("country-artist-\(artist.id)")
        }
    }

    @ViewBuilder private var countryPreview: some View {
        if showsCountryPreview {
            CountryBorderPreview(countryCode: countryCode, loadedMap: overlayLoader.loadedMap)
                .frame(width: 240, height: 180).frame(maxWidth: .infinity)
        }
    }
}

private struct CountryArtistLayoutPicker: View {
    @Binding var layout: ArtistPresentationMode

    var body: some View {
        Menu {
            Picker("artists.view.layout", selection: $layout) {
                ForEach([ArtistPresentationMode.grid, .list], id: \.self) { option in
                    Label(option.localizedTitle, systemImage: option.systemImageName).tag(option)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label(layout.localizedTitle, systemImage: layout.systemImageName)
        }
        .labelStyle(.iconOnly)
    }
}

private struct CountryBorderPreview: View {
    let countryCode: String
    let loadedMap: LoadedWorldCountryMap?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let path = loadedMap?.previewPath(for: countryCode, size: proxy.size, inset: 4) {
                    path.fill(Color.rudolstadt.opacity(0.18))
                        .overlay { path.stroke(Color.rudolstadt, lineWidth: 2) }
                } else {
                    Image(systemName: "globe.europe.africa.fill").font(.system(size: 34))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
