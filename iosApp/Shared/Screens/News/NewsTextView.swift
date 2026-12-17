//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import Nuke
import RudolstadtCore
import SwiftUI

struct NewsTextView: View {
    let text: String
    let mentions: [ProgramInlineMention]
    let isSubtitle: Bool
    let onInternalLink: (URL) -> Bool

    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.displayScale) private var displayScale
    @ScaledMetric(relativeTo: .body) private var thumbnailSide: CGFloat = 72
    @State private var images: [URL: PlatformImage] = [:]
    @State private var previews: [String: NewsLinkPreview] = [:]

    private var webURLs: [URL] {
        Array(
            Set(
                detectedNewsLinks(in: text).map(\.url)
                    .filter { NewsLinkPreviews.shared.requestURL(url: $0.absoluteString) != nil })
        )
        .sorted { $0.absoluteString < $1.absoluteString }
    }

    private var imageURLs: [URL] {
        Array(
            Set(
                mentions.compactMap { $0.artist?.thumbImageUrl ?? $0.artist?.fullImageUrl }
                    + previews.values.compactMap { $0.imageURL.flatMap(URL.init(string:)) })
        )
        .sorted { $0.absoluteString < $1.absoluteString }
    }

    var body: some View {
        NativeNewsText(
            text: text, mentions: mentions, images: images, isSubtitle: isSubtitle, colorScheme: colorScheme,
            dynamicTypeSize: dynamicTypeSize, previews: previews
        ) { url in if !onInternalLink(url) { openURL(url) } }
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
            for url in imageURLs where images[url] == nil {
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
