import SwiftUI

struct LocalizedArtistCountry: Identifiable, Equatable {
    var countryCode: String? = nil
    let name: String
    var id: String { name }
}

struct ArtistDetailCountryTags: View {
    let countries: [LocalizedArtistCountry]
    let appearance: DetailTag.Appearance
    var onCountrySelected: ((String) -> Void)? = nil

    var body: some View {
        if !countries.isEmpty {
            DetailTags {
                ForEach(countries) { country in
                    if let code = country.countryCode, let onCountrySelected {
                        Button {
                            onCountrySelected(code)
                        } label: {
                            tag(country.name, showsDisclosure: true).frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        tag(country.name)
                    }
                }
            }
        }
    }

    private func tag(_ name: String, showsDisclosure: Bool = false) -> some View {
        DetailTag(
            title: name, systemImage: "globe.europe.africa.fill", appearance: appearance,
            showsDisclosure: showsDisclosure)
    }
}

struct ArtistDetailScreenContent<Artwork: View, Rating: View, Program: View, Related: View>: View {
    let title: String
    var summary: String?
    var note: String?
    var isMetadataAvailable = true
    var countries: [LocalizedArtistCountry] = []
    var description: String?
    var profileAccessibilityIdentifier = "artist-profile"
    var usesEdgeToEdgeHero = false
    var allowsColumns = false
    var horizontalMargin: CGFloat = 16
    var isTitleVisible = true
    var scrollRequestID: Int? = nil
    var scrollTargetID: Int? = nil
    let onTitleVisibilityChange: (Bool) -> Void
    var onCountrySelected: ((String) -> Void)? = nil
    var onEditNote: (() -> Void)? = nil
    @ViewBuilder let artwork: (ArtistDetailImagePresentation) -> Artwork
    @ViewBuilder let rating: (Bool) -> Rating
    @ViewBuilder let program: (CGFloat) -> Program
    @ViewBuilder let related: (CGFloat) -> Related
    @Environment(\.artistDetailTheme) private var theme

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var minimumInformationWidth: CGFloat = 360
    private var sectionSpacing: CGFloat { dynamicTypeSize.isAccessibilitySize ? 24 : 20 }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            if #available(iOS 16.0, macOS 13.0, *), allowsColumns, !dynamicTypeSize.isAccessibilitySize,
                width >= 220 + minimumInformationWidth + 3 * horizontalMargin
            {
                ViewThatFits(in: .vertical) {
                    HStack(alignment: .top, spacing: 0) {
                        profileColumn
                            .accessibilityIdentifier(profileAccessibilityIdentifier)
                            .frame(width: min(320, max(220, width / 3))).padding(.leading, horizontalMargin)
                            .padding(.vertical, 12).onAppear { onTitleVisibilityChange(true) }
                        detailScrollView(showsProfile: false).frame(idealHeight: 0)
                    }
                    detailScrollView(showsProfile: true)
                }
            } else {
                detailScrollView(showsProfile: true)
            }
        }
        .background(theme.pageBackground)
    }

    private func column<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().frame(maxWidth: 720, alignment: .leading).padding(.horizontal, horizontalMargin)
            .frame(maxWidth: .infinity, alignment: .center).background(theme.pageBackground)
    }

    private func detailScrollView(showsProfile: Bool) -> some View {
        let showsHero = usesEdgeToEdgeHero && showsProfile && !dynamicTypeSize.isAccessibilitySize
        let showsInlineIdentity = showsProfile && !showsHero
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if showsHero { hero }
                    column {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            if showsInlineIdentity {
                                ArtistDetailInlineHeader(
                                    title: title, onTitleVisibilityChange: onTitleVisibilityChange
                                ) {
                                    artwork(.inset)
                                } tags: {
                                    tags(.inline)
                                } rating: {
                                    rating(false)
                                }
                            }
                            ArtistDetailIntroContent(
                                summary: summary, note: note,
                                topPadding: showsInlineIdentity ? sectionSpacing : 12, onEditNote: onEditNote
                            )
                            .disabled(!isMetadataAvailable)
                            program(sectionSpacing)
                        }
                        .padding(.top, showsInlineIdentity ? 8 : 0)
                    }
                    column {
                        VStack(spacing: 0) {
                            ArtistDescriptionBlock(description: description)
                                .padding(.top, dynamicTypeSize.isAccessibilitySize ? 28 : 24)
                            related(sectionSpacing)
                        }
                        .padding(.bottom, dynamicTypeSize.isAccessibilitySize ? 24 : 20)
                    }
                }
            }
            .task(id: scrollRequestID) {
                guard let scrollTargetID else { return }
                await Task.yield()
                guard !Task.isCancelled else { return }
                reader.scrollTo(scrollTargetID, anchor: .center)
            }
        }
        .ignoresSafeArea(.container, edges: showsHero ? .top : [])
        .modifier(DetailTopScrollEdgeEffect(isHidden: showsHero && isTitleVisible))
    }

    func tags(_ appearance: DetailTag.Appearance) -> some View {
        ArtistDetailCountryTags(
            countries: countries, appearance: appearance, onCountrySelected: onCountrySelected)
    }
}
