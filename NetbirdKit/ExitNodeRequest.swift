//
//  ExitNodeRequest.swift
//  NetBird
//
//  An exit node change asked for from outside the app's own UI (a Top Shelf
//  card), which may arrive before the network map has: on a cold launch the
//  link is handled once the tunnel state is known, but the routes are read
//  from the extension afterwards. The request waits for them, briefly.
//

import Foundation

enum ExitNodeRequest: Equatable {
    case use(name: String)
    case stop

    /// How long a request may wait for the routes. A link acted on much later
    /// would change the exit node long after the user pressed the card.
    static let lifetime: TimeInterval = 30

    enum Resolution: Equatable {
        /// Select the exit node with this name.
        case select(name: String)
        /// Clear the exit node in use.
        case deselect
        /// Nothing to change, or nothing that can be changed: drop the request.
        case done
        /// No routes known yet: keep the request for the next read.
        case wait
    }

    /// - Parameters:
    ///   - exitNodes: names of the exit nodes in the current network map.
    ///   - selected: the exit node in use, if any.
    func resolve(exitNodes: [String], selected: String?) -> Resolution {
        // With no exit node in the list there is either no network map yet or none
        // in it; the request expires in the second case.
        guard !exitNodes.isEmpty else { return .wait }
        switch self {
        case .use(let name):
            guard exitNodes.contains(name), selected != name else { return .done }
            return .select(name: name)
        case .stop:
            return selected == nil ? .done : .deselect
        }
    }
}
