//
// Created by Leon on 27.02.20.
// Copyright (c) 2020 Leon Georgi. All rights reserved.
//

import Foundation
import Nuke
import RudolstadtCore
import SwiftUI

struct NativeNewsText {
    let text: String
    let mentions: [ProgramInlineMention]
    let images: [URL: PlatformImage]
    let isSubtitle: Bool
    let colorScheme: ColorScheme
    let dynamicTypeSize: DynamicTypeSize
    var previews: [String: NewsLinkPreview] = [:]
    let onOpenURL: (URL) -> Void
}

#if os(iOS)
fileprivate struct NewsTextRenderInput: Equatable {
    let text: String
    let mentions: [ProgramInlineMention]
    let isSubtitle: Bool
    let font: UIFont
    let accent: UIColor
    let colorScheme: ColorScheme
    let width: CGFloat
}

final class NewsUIKitTextView: UITextView {
    fileprivate var renderInput: NewsTextRenderInput?
    private var renderedImages: [URL: ObjectIdentifier] = [:]
    private var renderedPreviews: [String: NewsLinkPreview] = [:]

    func updateAttachments(images: [URL: PlatformImage], previews: [String: NewsLinkPreview]) {
        let imageIDs = images.mapValues(ObjectIdentifier.init)
        guard renderedImages != imageIDs || renderedPreviews != previews else { return }
        var updates: [NSRange] = []
        textStorage.enumerateAttribute(.attachment, in: NSRange(location: 0, length: textStorage.length)) {
            value, range, _ in
            guard let attachment = value as? NewsInlineAttachment else { return }
            let imageChanged = attachment.imageURL.map { renderedImages[$0] != imageIDs[$0] } ?? false
            let previewChanged = attachment.previewURL.map { renderedPreviews[$0] != previews[$0] } ?? false
            guard imageChanged || previewChanged, let render = attachment.renderImage else { return }
            attachment.image = render(images, previews)
            if let url = attachment.previewURL {
                let preview = previews[url]
                attachment.imageURL = preview?.imageURL.flatMap(URL.init(string:))
                attachment.accessibilityLabel =
                    (preview?.title ?? attachment.displayLabel ?? url) + ", "
                    + (preview?.domain ?? NewsLinkPreviews.shared.domain(url: url))
            }
            updates.append(range)
        }
        renderedImages = imageIDs
        renderedPreviews = previews
        guard !updates.isEmpty else { return }
        // Replacing attributedText resets TextKit's layout and selection for the whole article.
        // Report only the attachment ranges whose pixels changed; their bounds stay fixed.
        textStorage.beginEditing()
        for range in updates { textStorage.edited(.editedAttributes, range: range, changeInLength: 0) }
        textStorage.endEditing()
    }
}

extension NativeNewsText: UIViewRepresentable {
    func makeUIView(context: Context) -> NewsUIKitTextView {
        // The UIKit factory imported as init(usingTextLayoutManager:) bypasses Swift subclass state initialization.
        let view = NewsUIKitTextView(frame: .zero, textContainer: nil)
        view.isEditable = false
        view.isScrollEnabled = false
        view.isSelectable = true
        // UIKit's drag lift can invalidate ranges around linked inline attachments.
        // These read-only articles keep selection and link menus without text dragging.
        view.textDragInteraction?.isEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: NewsUIKitTextView, context: Context) {
        context.coordinator.onOpenURL = onOpenURL
        context.coordinator.mentions = mentions
        updateText(view, width: view.bounds.width > 0 ? view.bounds.width : 260)
    }

    @MainActor private func updateText(_ view: NewsUIKitTextView, width: CGFloat) {
        var font = UIFont.preferredFont(
            forTextStyle: isSubtitle ? .title3 : .body, compatibleWith: view.traitCollection)
        if isSubtitle, let descriptor = font.fontDescriptor.withSymbolicTraits(.traitBold) {
            font = UIFont(descriptor: descriptor, size: font.pointSize)
        }
        let input = NewsTextRenderInput(
            text: text, mentions: mentions, isSubtitle: isSubtitle, font: font, accent: view.tintColor,
            colorScheme: colorScheme, width: width)
        guard view.renderInput != input else {
            view.updateAttachments(images: images, previews: previews)
            return
        }
        view.renderInput = input
        view.linkTextAttributes = [.foregroundColor: view.tintColor as Any]
        view.attributedText = newsAttributedText(
            text, mentions: mentions, images: images, isSubtitle: isSubtitle, font: font,
            accent: view.tintColor, colorScheme: colorScheme, maxWidth: width, previews: previews)
        view.accessibilityIdentifier = isSubtitle ? "news-inline-subtitle" : "news-inline-content"
        view.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: NewsUIKitTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0 else { return nil }
        updateText(uiView, width: width)
        return uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    func makeCoordinator() -> Coordinator { Coordinator(onOpenURL: onOpenURL) }

    final class Coordinator: NSObject, UITextViewDelegate {
        var onOpenURL: (URL) -> Void
        var mentions: [ProgramInlineMention] = []
        init(onOpenURL: @escaping (URL) -> Void) { self.onOpenURL = onOpenURL }

        func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction)
            -> UIAction?
        {
            let url: URL
            switch textItem.content {
            case .link(let link): url = link
            case .textAttachment(let attachment):
                guard let attachment = attachment as? NewsInlineAttachment else { return defaultAction }
                url = attachment.destination
            default: return defaultAction
            }
            return UIAction { [weak self] _ in self?.onOpenURL(url) }
        }

        func textView(_ textView: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu: UIMenu)
            -> UITextItem.MenuConfiguration?
        {
            let url: URL
            switch textItem.content {
            case .link(let link): url = link
            case .textAttachment(let attachment):
                guard let attachment = attachment as? NewsInlineAttachment else {
                    return .init(menu: defaultMenu)
                }
                url = attachment.destination
            default: return .init(menu: defaultMenu)
            }
            if let artist = mentions.compactMap(\.artist)
                .first(where: { inlineArtistLinkURL(for: $0) == url })
            {
                return .init(
                    preview: nil,
                    menu: UIMenu(
                        title: artist.formattedName,
                        children: [
                            UIAction(
                                title: NSLocalizedString("news.open_artist", comment: ""),
                                image: UIImage(systemName: "theatermasks.fill")
                            ) { [weak self] _ in self?.onOpenURL(url) }
                        ]))
            }
            if let stage = mentions.compactMap(\.place).first(where: { inlineStageLinkURL(for: $0) == url }) {
                return .init(
                    preview: nil,
                    menu: UIMenu(
                        title: stage.localizedName,
                        children: [
                            UIAction(
                                title: NSLocalizedString("news.open_stage", comment: ""),
                                image: UIImage(systemName: "mappin.and.ellipse")
                            ) { [weak self] _ in self?.onOpenURL(url) }
                        ]))
            }
            let email = NewsMailLinks.shared.address(url: url.absoluteString)
            guard email != nil || ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
                return .init(menu: defaultMenu)
            }
            return .init(
                preview: nil,
                menu: UIMenu(
                    title: email ?? url.absoluteString,
                    children: [
                        UIAction(
                            title: NSLocalizedString(
                                email != nil ? "news.write_email" : "news.open_link", comment: ""),
                            image: UIImage(systemName: email != nil ? "envelope" : "arrow.up.right")
                        ) { [weak self] _ in self?.onOpenURL(url) },
                        UIAction(
                            title: NSLocalizedString(
                                email != nil ? "copy.email.title" : "copy.link.title", comment: ""),
                            image: UIImage(systemName: "doc.on.doc")
                        ) { _ in UIPasteboard.general.string = email ?? url.absoluteString }
                    ]))
        }
    }
}
#else
extension NativeNewsText: NSViewRepresentable {
    func makeNSView(context: Context) -> NewsMacTextView {
        let view = NewsMacTextView()
        view.isEditable = false
        view.isSelectable = true
        view.drawsBackground = false
        view.textContainerInset = .zero
        view.textContainer?.lineFragmentPadding = 0
        view.textContainer?.widthTracksTextView = true
        view.isHorizontallyResizable = false
        view.isVerticallyResizable = true
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ view: NewsMacTextView, context: Context) {
        context.coordinator.onOpenURL = onOpenURL
        view.onOpenURL = onOpenURL
        let font = NSFont.systemFont(
            ofSize: isSubtitle ? 20 : NSFont.systemFontSize, weight: isSubtitle ? .bold : .regular)
        let accent = NSColor.controlAccentColor
        view.linkTextAttributes = [.foregroundColor: accent]
        view.textStorage?
            .setAttributedString(
                newsAttributedText(
                    text, mentions: mentions, images: images, isSubtitle: isSubtitle, font: font,
                    accent: accent, colorScheme: colorScheme,
                    maxWidth: view.bounds.width > 0 ? view.bounds.width : 260, previews: previews))
        view.invalidateIntrinsicContentSize()
    }

    @available(macOS 13.0, *) func sizeThatFits(
        _ proposal: ProposedViewSize, nsView: NewsMacTextView, context: Context
    ) -> CGSize? {
        guard let width = proposal.width, width > 0 else { return nil }
        return nsView.contentSize(width: width)
    }

    func makeCoordinator() -> Coordinator { Coordinator(onOpenURL: onOpenURL) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var onOpenURL: (URL) -> Void
        init(onOpenURL: @escaping (URL) -> Void) { self.onOpenURL = onOpenURL }

        func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
            guard let url = link as? URL else { return false }
            onOpenURL(url)
            return true
        }
    }
}

private final class NewsMacTextView: NSTextView {
    var onOpenURL: ((URL) -> Void)?

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let layoutManager, let textContainer else { return super.menu(for: event) }
        var point = convert(event.locationInWindow, from: nil)
        point.x -= textContainerOrigin.x
        point.y -= textContainerOrigin.y
        let glyph = layoutManager.glyphIndex(for: point, in: textContainer)
        guard glyph < layoutManager.numberOfGlyphs,
            layoutManager.boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: textContainer)
                .contains(point)
        else { return super.menu(for: event) }
        let index = layoutManager.characterIndexForGlyph(at: glyph)
        guard let url = textStorage?.attribute(.link, at: index, effectiveRange: nil) as? URL,
            ["http", "https", "mailto"].contains(url.scheme?.lowercased() ?? "")
        else { return super.menu(for: event) }
        let menu = NSMenu()
        let email = NewsMailLinks.shared.address(url: url.absoluteString)
        let address = NSMenuItem(title: email ?? url.absoluteString, action: nil, keyEquivalent: "")
        address.isEnabled = false
        menu.addItem(address)
        for (title, action) in [
            (
                NSLocalizedString(email != nil ? "news.write_email" : "news.open_link", comment: ""),
                #selector(openWebLink(_:))
            ),
            (
                NSLocalizedString(email != nil ? "copy.email.title" : "copy.link.title", comment: ""),
                #selector(copyWebLink(_:))
            )
        ] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.representedObject = url
            menu.addItem(item)
        }
        return menu
    }

    @objc private func openWebLink(_ sender: NSMenuItem) {
        if let url = sender.representedObject as? URL { onOpenURL?(url) }
    }

    @objc private func copyWebLink(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(
            NewsMailLinks.shared.address(url: url.absoluteString) ?? url.absoluteString, forType: .string)
    }

    func contentSize(width: CGFloat) -> CGSize {
        guard let textContainer, let layoutManager else { return .zero }
        textContainer.containerSize = CGSize(width: width, height: .greatestFiniteMagnitude)
        layoutManager.ensureLayout(for: textContainer)
        return CGSize(width: width, height: ceil(layoutManager.usedRect(for: textContainer).height))
    }

    override var intrinsicContentSize: NSSize {
        CGSize(width: NSView.noIntrinsicMetric, height: contentSize(width: max(bounds.width, 1)).height)
    }

    override func setFrameSize(_ newSize: NSSize) {
        let changed = abs(frame.width - newSize.width) > 0.5
        super.setFrameSize(newSize)
        if changed { invalidateIntrinsicContentSize() }
    }
}
#endif
