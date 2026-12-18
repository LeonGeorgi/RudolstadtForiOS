//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import Nuke
import RudolstadtCore
import SwiftUI

struct NewsTextView: View {
    let text: NewsTextSection
    let isSubtitle: Bool
    let navigate: ((AppNavigationRoute) -> Void)?

    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.displayScale) private var displayScale
    @ScaledMetric(relativeTo: .body) private var thumbnailSide: CGFloat = 72
    @State private var images: [URL: PlatformImage] = [:]
    @State private var previews: [String: NewsLinkPreview] = [:]

    var body: some View {
        let webURLs = Set(
            text.links.lazy.filter { $0.mention == nil }.map(\.url)
                .filter {
                    NewsLinkPreviews.shared.requestURL(url: $0.absoluteString) != nil
                })
        let imageURLs = Set(
            text.links.compactMap { link in
                link.mention?.artist?.thumbImageUrl ?? link.mention?.artist?.fullImageUrl
            } + previews.values.compactMap { $0.imageURL.flatMap(URL.init(string:)) })
        NativeNewsText(
            text: text, images: images, isSubtitle: isSubtitle, colorScheme: colorScheme,
            dynamicTypeSize: dynamicTypeSize, previews: previews
        ) { url in
            let mention = text.mention(for: url)
            if let artist = mention?.artist {
                navigate?(.artist(id: artist.id, highlightedEventId: nil))
            } else if let stage = mention?.place {
                navigate?(.stage(id: stage.id, highlightedEventId: nil))
            } else {
                openURL(url)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: webURLs) {
            await withTaskGroup(of: (String, NewsLinkPreview?).self) { group in
                for url in webURLs {
                    group.addTask {
                        let cached = await NewsPreviewDiskCache.shared.read(url.absoluteString)
                        do {
                            let preview = try await awaitKotlinRequest { request in
                                try await sharedRemoteClient.linkPreview(
                                    url: url.absoluteString, cached: cached, request: request)
                            }
                            if let preview, !Task.isCancelled {
                                await NewsPreviewDiskCache.shared.write(preview)
                            }
                            return (url.absoluteString, preview)
                        } catch { return (url.absoluteString, cached) }
                    }
                }
                for await (url, preview) in group {
                    guard !Task.isCancelled else { return }
                    if let preview { previews[url] = preview }
                }
            }
        }
        .task(id: imageURLs) {
            for url in imageURLs.sorted(by: { $0.absoluteString < $1.absoluteString })
            where images[url] == nil {
                do {
                    guard
                        let request = displayImageRequest(
                            for: url, size: CGSize(width: thumbnailSide, height: thumbnailSide),
                            scale: displayScale)
                    else { continue }
                    let image = try await ImagePipeline.shared.image(for: request)
                    guard !Task.isCancelled else { return }
                    images[url] = image
                } catch { if Task.isCancelled { return } }
            }
        }
    }
}
