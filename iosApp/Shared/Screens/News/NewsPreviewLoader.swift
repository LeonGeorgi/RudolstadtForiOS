//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import RudolstadtCore

extension NewsLinkPreview: @unchecked @retroactive Sendable {}

actor NewsPreviewLoader {
    static let shared = NewsPreviewLoader()

    func load(_ url: String) async -> NewsLinkPreview? {
        let file = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("news-link-previews", isDirectory: true)
            .appendingPathComponent(NewsLinkPreviews.shared.cacheKey(url: url) + ".json")
        let cached = file.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            .flatMap { NewsLinkPreviews.shared.decode(value: $0) }
        do {
            let preview = try await awaitKotlinRequest { request in
                try await sharedRemoteClient.linkPreview(url: url, cached: cached, request: request)
            }
            if let file, let preview, !Task.isCancelled { write(preview, to: file) }
            return preview
        } catch {
            return cached?.url == url ? cached : nil
        }
    }

    private func write(_ preview: NewsLinkPreview, to file: URL) {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try NewsLinkPreviews.shared.encode(preview: preview)
                .write(to: file, atomically: true, encoding: .utf8)
        } catch {
            // The system may evict or deny writes to this optional cache.
        }
    }
}
