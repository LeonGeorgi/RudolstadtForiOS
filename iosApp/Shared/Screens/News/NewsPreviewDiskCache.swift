//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import RudolstadtCore

extension NewsLinkPreview: @unchecked @retroactive Sendable {}

actor NewsPreviewDiskCache {
    static let shared = NewsPreviewDiskCache()
    private func file(for url: String) -> URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("news-link-previews", isDirectory: true)
            .appendingPathComponent(NewsLinkPreviews.shared.cacheKey(url: url) + ".json")
    }
    func read(_ url: String) -> NewsLinkPreview? {
        guard let file = file(for: url), let value = try? String(contentsOf: file, encoding: .utf8) else {
            return nil
        }
        return NewsLinkPreviews.shared.decode(value: value)
    }
    func write(_ preview: NewsLinkPreview) {
        guard let file = file(for: preview.url) else { return }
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
