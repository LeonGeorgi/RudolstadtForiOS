//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import Nuke
import RudolstadtCore
import SwiftUI

#if os(iOS)
import UIKit
typealias NewsFont = UIFont
typealias NewsColor = UIColor
#else
import AppKit
typealias NewsFont = NSFont
typealias NewsColor = NSColor
#endif

final class NewsInlineAttachment: NSTextAttachment {
    let destination: URL
    let displayLabel: String?
    var imageURL: URL?
    var previewURL: String?
    var renderImage: (@MainActor ([URL: PlatformImage], [String: NewsLinkPreview]) -> PlatformImage?)?

    init(destination: URL, displayLabel: String? = nil) {
        self.destination = destination
        self.displayLabel = displayLabel
        super.init(data: nil, ofType: nil)
    }

    required init?(coder: NSCoder) {
        guard let url = coder.decodeObject(of: NSURL.self, forKey: "destination") as URL? else { return nil }
        destination = url
        displayLabel = coder.decodeObject(of: NSString.self, forKey: "displayLabel") as String?
        super.init(coder: coder)
    }

    override func encode(with coder: NSCoder) {
        super.encode(with: coder)
        coder.encode(destination as NSURL, forKey: "destination")
        coder.encode(displayLabel as NSString?, forKey: "displayLabel")
    }
}

@MainActor func newsAttributedText(
    _ text: String, mentions: [ProgramInlineMention], images: [URL: PlatformImage] = [:], isSubtitle: Bool,
    font: NewsFont, accent: NewsColor, colorScheme: ColorScheme, maxWidth: CGFloat = 260,
    previews: [String: NewsLinkPreview] = [:]
) -> NSAttributedString {
    #if os(iOS)
    let foreground = UIColor.label
    #else
    let foreground = NSColor.labelColor
    #endif
    let result = NSMutableAttributedString(
        string: text, attributes: [.font: font, .foregroundColor: foreground])
    for link in detectedNewsLinks(in: text) {
        result.addAttributes(
            [.link: link.url, .underlineStyle: NSUnderlineStyle.single.rawValue], range: link.range)
    }
    for mention in mentions.sorted(by: { $0.range.start > $1.range.start }) {
        let destination = mention.artist.map(inlineArtistLinkURL) ?? mention.place.flatMap(inlineStageLinkURL)
        guard let destination else { continue }
        let range = mention.range.nsRange
        guard range.location >= 0, NSMaxRange(range) <= result.length else { continue }
        let attributes: [NSAttributedString.Key: Any] = [
            .link: destination, .foregroundColor: accent, .underlineStyle: NSUnderlineStyle.single.rawValue
        ]
        result.addAttributes(attributes, range: range)
        let scale = font.pointSize / (isSubtitle ? 20 : 17)
        let size: CGFloat = (mention.artist != nil && !isSubtitle ? 18 : 20) * scale
        let gap = 4 * scale
        if let image = newsInlineIcon(mention, images: images, size: size, gap: gap, colorScheme: colorScheme)
        {
            let attachment = NewsInlineAttachment(destination: destination)
            attachment.image = image
            attachment.bounds = CGRect(x: 0, y: (font.capHeight - size) / 2, width: size + gap, height: size)
            if let artist = mention.artist {
                attachment.imageURL = artist.thumbImageUrl ?? artist.fullImageUrl
                attachment.renderImage = { images, _ in
                    newsInlineIcon(mention, images: images, size: size, gap: gap, colorScheme: colorScheme)
                }
            }
            let prefix = NSMutableAttributedString(attachment: attachment)
            prefix.append(NSAttributedString(string: "\u{2060}"))
            prefix.addAttributes(
                attributes.merging([.font: font, .underlineStyle: 0]) { _, new in new },
                range: NSRange(location: 0, length: prefix.length))
            result.insert(prefix, at: range.location)
        }
    }
    var webLinks: [(NSRange, URL)] = []
    result.enumerateAttribute(.link, in: NSRange(location: 0, length: result.length)) { value, range, _ in
        if let url = value as? URL, ["http", "https", "mailto"].contains(url.scheme?.lowercased() ?? "") {
            webLinks.append((range, url))
        }
    }
    for (range, url) in webLinks.reversed() {
        let displayed = result.attributedSubstring(from: range).string
        let email = NewsMailLinks.shared.address(url: url.absoluteString)
        guard
            let label = email ?? NewsWebLinks.shared.label(url: url.absoluteString, displayedText: displayed)
        else { continue }
        let attachment: NewsInlineAttachment
        if email == nil {
            let preview = previews[url.absoluteString]
            attachment = newsPreviewAttachment(
                url: url, preview: preview, fallback: label,
                image: preview?.imageURL.flatMap(URL.init(string:))
                    .flatMap { images[$0] ?? cachedRemoteImage(for: $0) }, font: font, accent: accent,
                colorScheme: colorScheme, maxWidth: maxWidth)
            attachment.previewURL = url.absoluteString
            attachment.imageURL = preview?.imageURL.flatMap(URL.init(string:))
            attachment.renderImage = { images, previews in
                let preview = previews[url.absoluteString]
                let image = preview?.imageURL.flatMap(URL.init(string:))
                    .flatMap { images[$0] ?? cachedRemoteImage(for: $0) }
                return newsPreviewAttachment(
                    url: url, preview: preview, fallback: label, image: image, font: font, accent: accent,
                    colorScheme: colorScheme, maxWidth: maxWidth
                )
                .image
            }
        } else {
            attachment = newsWebAttachment(
                url: url, label: label, font: font, accent: accent, colorScheme: colorScheme,
                maxWidth: maxWidth, isEmail: email != nil)
        }
        let chip = NSMutableAttributedString(attachment: attachment)
        chip.addAttributes(
            [.link: url, .font: font, .underlineStyle: 0], range: NSRange(location: 0, length: chip.length))
        result.replaceCharacters(in: range, with: chip)
    }
    return result
}

@MainActor private func newsWebAttachment(
    url: URL, label: String, font: NewsFont, accent: NewsColor, colorScheme: ColorScheme, maxWidth: CGFloat,
    isEmail: Bool
) -> NewsInlineAttachment {
    let scale = font.pointSize / 17
    let chipFont = NewsFont.systemFont(ofSize: font.pointSize * 0.76, weight: .medium)
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineBreakMode = .byTruncatingTail
    #if os(iOS)
    let tint = accent.resolvedColor(
        with: UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light))
    #else
    let tint = accent
    #endif
    let attributes: [NSAttributedString.Key: Any] = [
        .font: chipFont, .foregroundColor: tint, .paragraphStyle: paragraph
    ]
    let measured = (label as NSString).size(withAttributes: attributes)
    let iconSpace: CGFloat = isEmail ? 22 * scale : 0
    let size = CGSize(
        width: min(max(maxWidth, 1), ceil(measured.width + 16 * scale + iconSpace)),
        height: ceil(max(measured.height + 6 * scale, 26 * scale)))
    let draw: (CGContext) -> Void = { context in
        context.addPath(
            CGPath(
                roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 6 * scale,
                cornerHeight: 6 * scale, transform: nil))
        context.setFillColor(tint.withAlphaComponent(colorScheme == .dark ? 0.22 : 0.12).cgColor)
        context.fillPath()
        if isEmail {
            let iconRect = CGRect(
                x: 8 * scale, y: (size.height - 16 * scale) / 2, width: 16 * scale, height: 16 * scale)
            #if os(iOS)
            if let icon = UIImage(systemName: "envelope")?.withTintColor(tint, renderingMode: .alwaysOriginal)
            {
                icon.draw(in: newsAspectFitRect(imageSize: icon.size, target: iconRect))
            }
            #else
            ("✉︎" as NSString)
                .draw(
                    in: iconRect,
                    withAttributes: [.font: NewsFont.systemFont(ofSize: 16 * scale), .foregroundColor: tint])
            #endif
        }
        let textRect = CGRect(
            x: 8 * scale + iconSpace, y: (size.height - measured.height) / 2,
            width: max(0, size.width - 16 * scale - iconSpace), height: measured.height)
        (label as NSString).draw(in: textRect, withAttributes: attributes)
    }
    let image: PlatformImage
    #if os(iOS)
    image = UIGraphicsImageRenderer(size: size).image { draw($0.cgContext) }
    #else
    image = NSImage(size: size, flipped: false) { _ in
        guard let context = NSGraphicsContext.current?.cgContext else { return false }
        draw(context)
        return true
    }
    #endif
    let attachment = NewsInlineAttachment(destination: url, displayLabel: label)
    attachment.image = image
    attachment.bounds = CGRect(
        x: 0, y: (font.capHeight - size.height) / 2, width: size.width, height: size.height)
    #if os(iOS)
    attachment.accessibilityLabel = label
    attachment.accessibilityValue = url.absoluteString
    #endif
    return attachment
}

func newsAspectFillRect(imageSize: CGSize, target: CGRect) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0 else { return target }
    let factor = max(target.width / imageSize.width, target.height / imageSize.height)
    let size = CGSize(width: imageSize.width * factor, height: imageSize.height * factor)
    return CGRect(
        x: target.midX - size.width / 2, y: target.midY - size.height / 2, width: size.width,
        height: size.height)
}

func newsAspectFitRect(imageSize: CGSize, target: CGRect) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0 else { return target }
    let factor = min(target.width / imageSize.width, target.height / imageSize.height)
    let size = CGSize(width: imageSize.width * factor, height: imageSize.height * factor)
    return CGRect(
        x: target.midX - size.width / 2, y: target.midY - size.height / 2, width: size.width,
        height: size.height)
}

@MainActor private func newsPreviewAttachment(
    url: URL, preview: NewsLinkPreview?, fallback: String, image: PlatformImage?, font: NewsFont,
    accent: NewsColor, colorScheme: ColorScheme, maxWidth: CGFloat
) -> NewsInlineAttachment {
    let scale = font.pointSize / 17
    let size = CGSize(width: max(1, maxWidth), height: 92 * scale)
    let padding = min(10 * scale, size.width / 10)
    let side = min(72 * scale, size.width * 0.28)
    let thumbnail = CGRect(x: padding, y: (size.height - side) / 2, width: side, height: side)
    let title = preview?.title ?? fallback
    let domain = preview?.domain ?? NewsLinkPreviews.shared.domain(url: url.absoluteString)
    #if os(iOS)
    let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
    let tint = accent.resolvedColor(with: traits)
    let titleColor = UIColor.label.resolvedColor(with: traits)
    let domainColor = UIColor.secondaryLabel.resolvedColor(with: traits)
    #else
    let tint = accent
    let titleColor = NSColor.labelColor
    let domainColor = NSColor.secondaryLabelColor
    #endif
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineBreakMode = .byTruncatingTail
    let titleFont = NewsFont.systemFont(ofSize: 15 * scale, weight: .medium)
    let domainFont = NewsFont.systemFont(ofSize: 12 * scale)
    let titleParagraph = NSMutableParagraphStyle()
    titleParagraph.lineBreakMode = .byWordWrapping
    let draw: (CGContext) -> Void = { context in
        context.addPath(
            CGPath(
                roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 12 * scale,
                cornerHeight: 12 * scale, transform: nil))
        context.setFillColor(tint.withAlphaComponent(colorScheme == .dark ? 0.22 : 0.12).cgColor)
        context.fillPath()
        context.saveGState()
        context.addPath(
            CGPath(roundedRect: thumbnail, cornerWidth: 8 * scale, cornerHeight: 8 * scale, transform: nil))
        context.clip()
        context.setFillColor(tint.withAlphaComponent(0.12).cgColor)
        context.fill(thumbnail)
        if let image {
            image.draw(in: newsAspectFillRect(imageSize: image.size, target: thumbnail))
        } else {
            let glyph = "↗" as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NewsFont.systemFont(ofSize: min(side * 0.4, 26 * scale)), .foregroundColor: tint
            ]
            let measured = glyph.size(withAttributes: attributes)
            glyph.draw(
                at: CGPoint(x: thumbnail.midX - measured.width / 2, y: thumbnail.midY - measured.height / 2),
                withAttributes: attributes)
        }
        context.restoreGState()
        let x = thumbnail.maxX + 12 * scale
        let width = max(0, size.width - x - padding)
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: titleFont, .foregroundColor: titleColor, .paragraphStyle: titleParagraph
        ]
        let measured = (title as NSString)
            .boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: titleAttributes,
                context: nil)
        let titleHeight = min(ceil(measured.height), 36 * scale)
        let domainHeight = 18 * scale
        let top = (size.height - titleHeight - domainHeight - 6 * scale) / 2
        (title as NSString)
            .draw(
                with: CGRect(x: x, y: top, width: width, height: titleHeight),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: titleAttributes,
                context: nil)
        (domain as NSString)
            .draw(
                in: CGRect(x: x, y: top + titleHeight + 6 * scale, width: width, height: domainHeight),
                withAttributes: [.font: domainFont, .foregroundColor: domainColor, .paragraphStyle: paragraph]
            )
    }
    let bitmap: PlatformImage
    #if os(iOS)
    bitmap = UIGraphicsImageRenderer(size: size).image { draw($0.cgContext) }
    #else
    bitmap = NSImage(size: size, flipped: false) { _ in
        guard let context = NSGraphicsContext.current?.cgContext else { return false }
        draw(context)
        return true
    }
    #endif
    let attachment = NewsInlineAttachment(destination: url, displayLabel: title)
    attachment.image = bitmap
    attachment.bounds = CGRect(x: 0, y: font.descender, width: size.width, height: size.height)
    #if os(iOS)
    attachment.accessibilityLabel = title + ", " + domain
    attachment.accessibilityValue = url.absoluteString
    #endif
    return attachment
}

@MainActor private func newsInlineIcon(
    _ mention: ProgramInlineMention, images: [URL: PlatformImage], size: CGFloat, gap: CGFloat,
    colorScheme: ColorScheme
) -> PlatformImage? {
    let stageCode = mention.place?.displayCode?.trimmingCharacters(in: .whitespacesAndNewlines)
    guard mention.artist != nil || stageCode?.isEmpty == false else { return nil }
    let canvas = CGSize(width: size + gap, height: size)
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    let draw: (CGContext) -> Void = { context in
        context.saveGState()
        defer { context.restoreGState() }
        if let artist = mention.artist {
            context.addEllipse(in: rect)
            context.clip()
            let url = artist.thumbImageUrl ?? artist.fullImageUrl
            let image =
                url.flatMap { images[$0] ?? cachedRemoteImage(for: $0) }
                ?? (url == nil ? PlatformImage(named: "placeholder_thumb") : nil)
            if let image, image.size.width > 0, image.size.height > 0 {
                let factor = max(size / image.size.width, size / image.size.height)
                let width = image.size.width * factor
                let height = image.size.height * factor
                image.draw(
                    in: CGRect(x: (size - width) / 2, y: (size - height) / 2, width: width, height: height))
            } else {
                context.setFillColor(NewsColor.gray.withAlphaComponent(0.12).cgColor)
                context.fill(rect)
            }
        } else if let stage = mention.place, let code = stageCode, !code.isEmpty {
            let base = NewsColor(StageNumber.baseColor(for: stage, colorScheme: colorScheme))
            #if os(iOS)
            let tint = base.resolvedColor(
                with: UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light))
            #else
            let tint = base
            #endif
            context.addPath(
                CGPath(roundedRect: rect, cornerWidth: size * 0.25, cornerHeight: size * 0.25, transform: nil)
            )
            context.setFillColor(tint.withAlphaComponent(0.2).cgColor)
            context.fillPath()
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NewsFont.systemFont(ofSize: size * 0.56, weight: .semibold), .foregroundColor: tint
            ]
            let glyph = code as NSString
            let measured = glyph.size(withAttributes: attributes)
            glyph.draw(
                at: CGPoint(x: (size - measured.width) / 2, y: (size - measured.height) / 2),
                withAttributes: attributes)
        }
    }
    #if os(iOS)
    return UIGraphicsImageRenderer(size: canvas).image { draw($0.cgContext) }
    #else
    return NSImage(size: canvas, flipped: false) { _ in
        guard let context = NSGraphicsContext.current?.cgContext else { return false }
        draw(context)
        return true
    }
    #endif
}
