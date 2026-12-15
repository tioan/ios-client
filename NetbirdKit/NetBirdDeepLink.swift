//
//  NetBirdDeepLink.swift
//  NetBird
//
//  The `netbird://` links other surfaces hand to the app: the iOS Home Screen
//  widget and the tvOS Top Shelf. Building and parsing live in one place so a
//  link an extension draws is always one the app understands.
//

import Foundation

enum NetBirdDeepLink: Equatable {
    case login
    case connect
    case disconnect
    /// Use the exit node with this route name (the network id the core reports,
    /// as `RoutesSelectionInfo.name` holds it).
    case useExitNode(name: String)
    case stopExitNode
    /// Show the exit node list.
    case exitNodes
    case peers
    /// Only bring the app to the front.
    case open

    static let scheme = "netbird"

    var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .login:
            components.host = "login"
        case .connect:
            components.host = "connect"
        case .disconnect:
            components.host = "disconnect"
        case .useExitNode(let name):
            components.host = "exit-node"
            components.path = "/use"
            components.queryItems = [URLQueryItem(name: "name", value: name)]
        case .stopExitNode:
            components.host = "exit-node"
            components.path = "/stop"
        case .exitNodes:
            components.host = "exit-node"
        case .peers:
            components.host = "peers"
        case .open:
            components.host = "open"
        }
        // Scheme and host are fixed ASCII and the query is percent-encoded by
        // URLComponents, so this cannot fail.
        return components.url!
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return nil
        }
        switch components.host {
        // The widget's links never carried a path; any is ignored, as before.
        case "login": self = .login
        case "connect": self = .connect
        case "disconnect": self = .disconnect
        case "peers": self = .peers
        case "open": self = .open
        case "exit-node":
            switch components.path {
            case "", "/":
                self = .exitNodes
            case "/use":
                guard let name = components.queryItems?.first(where: { $0.name == "name" })?.value,
                      !name.isEmpty else { return nil }
                self = .useExitNode(name: name)
            case "/stop":
                self = .stopExitNode
            default:
                return nil
            }
        default:
            return nil
        }
    }
}
