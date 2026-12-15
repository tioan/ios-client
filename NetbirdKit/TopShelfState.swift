//
//  TopShelfState.swift
//  NetBird
//
//  What the tvOS Top Shelf extension shows, and the state it is drawn from.
//
//  The extension runs in its own process and cannot ask the tunnel anything, so
//  the app writes this state to the App Group whenever it changes and tells the
//  system to reload the Top Shelf. App and Top Shelf extension both run in the
//  user's context, where the App Group suite works; only the packet tunnel
//  extension is cut off from it on tvOS (see `Preferences.sharedUserDefaults`).
//
//  Kept free of UIKit and TVServices so the iOS test target can cover it.
//

import Foundation

struct TopShelfState: Codable, Equatable {
    enum Status: String, Codable {
        case connected
        case connecting
        case disconnecting
        case disconnected
    }

    var status: Status
    /// Names of the exit nodes in the current network map. Empty while disconnected.
    var exitNodes: [String]
    /// The exit node in use, if any.
    var selectedExitNode: String?
    /// The exit node used most recently; kept across disconnects so the card can
    /// offer it again.
    var lastExitNode: String?

    static let initial = TopShelfState(status: .disconnected, exitNodes: [], selectedExitNode: nil, lastExitNode: nil)

    /// The state to publish next: the given live values, with `lastExitNode`
    /// carried over from `previous` unless an exit node is in use now.
    static func next(
        status: Status,
        exitNodes: [String],
        selectedExitNode: String?,
        previous: TopShelfState?
    ) -> TopShelfState {
        TopShelfState(
            status: status,
            exitNodes: exitNodes,
            selectedExitNode: selectedExitNode,
            lastExitNode: selectedExitNode ?? previous?.lastExitNode
        )
    }
}

/// Reads and writes `TopShelfState` in the App Group suite.
enum TopShelfStateStore {
    static let key = "netbird.topShelf.state"

    static func load(from defaults: UserDefaults?) -> TopShelfState? {
        guard let data = defaults?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(TopShelfState.self, from: data)
    }

    /// - Returns: true when the stored state changed, i.e. the Top Shelf needs a reload.
    @discardableResult
    static func save(_ state: TopShelfState, to defaults: UserDefaults?) -> Bool {
        guard let defaults, load(from: defaults) != state,
              let data = try? JSONEncoder().encode(state) else { return false }
        defaults.set(data, forKey: key)
        return true
    }
}

/// One Top Shelf card.
struct TopShelfCard: Equatable {
    /// Stable per slot, so the system can keep focus on a card whose title changed.
    let identifier: String
    let title: String
    /// SF Symbol drawn on the card.
    let symbolName: String
    let link: NetBirdDeepLink
}

enum TopShelfCards {
    /// The card set agreed in netbirdio/netbird#8950: connection, exit node, peers.
    /// Offering the Apple TV as an exit node is left out (it depends on #8952).
    ///
    /// - Parameter state: nil when the app has not written any state yet; treated
    ///   as disconnected.
    static func cards(for state: TopShelfState?) -> [TopShelfCard] {
        let state = state ?? .initial
        var cards = [connectionCard(for: state)]
        if let exitNode = exitNodeCard(for: state) {
            cards.append(exitNode)
        }
        cards.append(TopShelfCard(identifier: "peers", title: "Peers", symbolName: "person.3.fill", link: .peers))
        return cards
    }

    private static func connectionCard(for state: TopShelfState) -> TopShelfCard {
        switch state.status {
        case .connected:
            return TopShelfCard(identifier: "connection", title: "Disconnect", symbolName: "power", link: .disconnect)
        case .disconnected:
            return TopShelfCard(identifier: "connection", title: "Connect", symbolName: "power", link: .connect)
        // A link that acts would race the transition; the app re-checks anyway, but a
        // card titled "Connecting…" should not disconnect.
        case .connecting:
            return TopShelfCard(identifier: "connection", title: "Connecting…", symbolName: "hourglass", link: .open)
        case .disconnecting:
            return TopShelfCard(identifier: "connection", title: "Disconnecting…", symbolName: "hourglass", link: .open)
        }
    }

    /// Only while connected: exit nodes come with the network map, and choosing one
    /// on a stopped tunnel has nothing to apply it to.
    private static func exitNodeCard(for state: TopShelfState) -> TopShelfCard? {
        guard state.status == .connected else { return nil }
        if let selected = state.selectedExitNode {
            return TopShelfCard(
                identifier: "exit-node",
                title: "Stop using exit node \(selected)",
                symbolName: "arrow.triangle.branch",
                link: .stopExitNode
            )
        }
        if let last = state.lastExitNode, state.exitNodes.contains(last) {
            return TopShelfCard(
                identifier: "exit-node",
                title: "Use exit node \(last)",
                symbolName: "arrow.triangle.branch",
                link: .useExitNode(name: last)
            )
        }
        guard !state.exitNodes.isEmpty else { return nil }
        return TopShelfCard(
            identifier: "exit-node",
            title: "Choose exit node",
            symbolName: "arrow.triangle.branch",
            link: .exitNodes
        )
    }
}
