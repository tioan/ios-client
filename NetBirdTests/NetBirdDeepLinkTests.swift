//
//  NetBirdDeepLinkTests.swift
//  NetBirdTests
//

import XCTest
@testable import NetBird

final class NetBirdDeepLinkTests: XCTestCase {

    private let all: [NetBirdDeepLink] = [
        .login, .connect, .disconnect,
        .useExitNode(name: "exit-aldrin"), .useExitNode(name: "home exit/åäö&x=1"),
        .stopExitNode, .exitNodes, .peers, .open,
    ]

    func testEveryLinkRoundTrips() {
        for link in all {
            XCTAssertEqual(NetBirdDeepLink(url: link.url), link, "\(link.url)")
        }
    }

    func testWidgetLinksKeepTheirURLs() {
        // The widget extension builds these by hand (WidgetConstants).
        XCTAssertEqual(NetBirdDeepLink.connect.url.absoluteString, "netbird://connect")
        XCTAssertEqual(NetBirdDeepLink.disconnect.url.absoluteString, "netbird://disconnect")
        XCTAssertEqual(NetBirdDeepLink.login.url.absoluteString, "netbird://login")
    }

    func testExitNodeLinks() {
        XCTAssertEqual(NetBirdDeepLink.useExitNode(name: "exit-aldrin").url.absoluteString,
                       "netbird://exit-node/use?name=exit-aldrin")
        XCTAssertEqual(NetBirdDeepLink.stopExitNode.url.absoluteString, "netbird://exit-node/stop")
        XCTAssertEqual(NetBirdDeepLink.exitNodes.url.absoluteString, "netbird://exit-node")
    }

    func testRejectsForeignAndMalformedLinks() {
        XCTAssertNil(NetBirdDeepLink(url: URL(string: "https://connect")!))
        XCTAssertNil(NetBirdDeepLink(url: URL(string: "netbird://unknown")!))
        XCTAssertNil(NetBirdDeepLink(url: URL(string: "netbird://exit-node/use")!))
        XCTAssertNil(NetBirdDeepLink(url: URL(string: "netbird://exit-node/use?name=")!))
        XCTAssertNil(NetBirdDeepLink(url: URL(string: "netbird://exit-node/other")!))
    }

    func testWidgetLinksIgnoreAPath() {
        XCTAssertEqual(NetBirdDeepLink(url: URL(string: "netbird://connect/now")!), .connect)
    }
}
