//
//  ContentProvider.swift
//  NetBirdTVTopShelf
//
//  Top Shelf cards for the tvOS app (netbirdio/netbird#8950). Each card is a
//  `netbird://` link the app resolves against the live tunnel state, the same
//  way it handles the iOS widget's links, so a card drawn from an older state
//  never does the wrong thing.
//

import TVServices
import UIKit

final class ContentProvider: TVTopShelfContentProvider {

    override func loadTopShelfContent() async -> (any TVTopShelfContent)? {
        let state = TopShelfStateStore.load(from: UserDefaults(suiteName: GlobalConstants.userPreferencesSuiteName))
        let items = TopShelfCards.cards(for: state).map(Self.item(for:))
        let collection = TVTopShelfItemCollection(items: items)
        collection.title = "NetBird"
        return TVTopShelfSectionedContent(sections: [collection])
    }

    private static func item(for card: TopShelfCard) -> TVTopShelfSectionedItem {
        let item = TVTopShelfSectionedItem(identifier: card.identifier)
        item.title = card.title
        item.imageShape = .square
        if let imageURL = CardImage.url(forSymbol: card.symbolName) {
            item.setImageURL(imageURL, for: .screenScale1x)
            item.setImageURL(imageURL, for: .screenScale2x)
        }
        let action = TVTopShelfAction(url: card.link.url)
        item.displayAction = action
        item.playAction = action
        return item
    }
}

/// Draws a card's SF Symbol on the brand colour once and caches it as a PNG: the
/// Top Shelf takes image URLs only, and rendering at runtime avoids shipping
/// pre-rendered symbol images.
enum CardImage {
    private static let size = CGSize(width: 400, height: 400)
    // NetBird brand orange (#F68330), as the app's AccentColor.
    private static let background = UIColor(red: 0.965, green: 0.514, blue: 0.188, alpha: 1)

    static func url(forSymbol symbolName: String) -> URL? {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let url = caches.appendingPathComponent("topshelf-\(symbolName).png")
        if FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        guard let data = render(symbolName: symbolName) else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func render(symbolName: String) -> Data? {
        let configuration = UIImage.SymbolConfiguration(pointSize: 160, weight: .semibold)
        guard let symbol = UIImage(systemName: symbolName, withConfiguration: configuration)?
            .withTintColor(.white, renderingMode: .alwaysOriginal) else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            background.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let origin = CGPoint(
                x: (size.width - symbol.size.width) / 2,
                y: (size.height - symbol.size.height) / 2
            )
            symbol.draw(at: origin)
        }
        return image.pngData()
    }
}
