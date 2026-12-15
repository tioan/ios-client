//
//  TopShelfCardsTests.swift
//  NetBirdTests
//

import XCTest
@testable import NetBird

final class TopShelfCardsTests: XCTestCase {

    private func state(
        _ status: TopShelfState.Status,
        exitNodes: [String] = [],
        selected: String? = nil,
        last: String? = nil
    ) -> TopShelfState {
        TopShelfState(status: status, exitNodes: exitNodes, selectedExitNode: selected, lastExitNode: last)
    }

    private func links(_ state: TopShelfState?) -> [NetBirdDeepLink] {
        TopShelfCards.cards(for: state).map(\.link)
    }

    func testNoStateYetOffersConnectAndPeers() {
        XCTAssertEqual(links(nil), [.connect, .peers])
    }

    func testConnectionCardFollowsTheState() {
        XCTAssertEqual(links(state(.disconnected)), [.connect, .peers])
        XCTAssertEqual(links(state(.connected)), [.disconnect, .peers])
        XCTAssertEqual(links(state(.connecting)), [.open, .peers])
        XCTAssertEqual(links(state(.disconnecting)), [.open, .peers])
    }

    func testExitNodeInUseOffersStop() {
        let cards = TopShelfCards.cards(for: state(.connected, exitNodes: ["a", "b"], selected: "b", last: "b"))
        XCTAssertEqual(cards.map(\.link), [.disconnect, .stopExitNode, .peers])
        XCTAssertEqual(cards[1].title, "Stop using exit node b")
    }

    func testLastExitNodeIsOfferedWhenStillInTheMap() {
        let cards = TopShelfCards.cards(for: state(.connected, exitNodes: ["a", "b"], last: "a"))
        XCTAssertEqual(cards.map(\.link), [.disconnect, .useExitNode(name: "a"), .peers])
        XCTAssertEqual(cards[1].title, "Use exit node a")
    }

    func testGoneLastExitNodeFallsBackToTheList() {
        XCTAssertEqual(links(state(.connected, exitNodes: ["b"], last: "a")), [.disconnect, .exitNodes, .peers])
    }

    func testNoExitNodeCardWithoutExitNodes() {
        XCTAssertEqual(links(state(.connected, last: "a")), [.disconnect, .peers])
    }

    func testNoExitNodeCardWhileNotConnected() {
        XCTAssertEqual(links(state(.disconnected, exitNodes: ["a"], last: "a")), [.connect, .peers])
        XCTAssertEqual(links(state(.connecting, exitNodes: ["a"], last: "a")), [.open, .peers])
    }

    func testCardIdentifiersAreStablePerSlot() {
        let up = TopShelfCards.cards(for: state(.connected, exitNodes: ["a"], selected: "a"))
        let down = TopShelfCards.cards(for: state(.disconnected))
        XCTAssertEqual(up.map(\.identifier), ["connection", "exit-node", "peers"])
        XCTAssertEqual(down.map(\.identifier), ["connection", "peers"])
    }

    func testNextStateRemembersTheLastExitNode() {
        let used = TopShelfState.next(status: .connected, exitNodes: ["a"], selectedExitNode: "a", previous: nil)
        XCTAssertEqual(used.lastExitNode, "a")
        let stopped = TopShelfState.next(status: .connected, exitNodes: ["a"], selectedExitNode: nil, previous: used)
        XCTAssertEqual(stopped.lastExitNode, "a")
        let down = TopShelfState.next(status: .disconnected, exitNodes: [], selectedExitNode: nil, previous: stopped)
        XCTAssertEqual(down.lastExitNode, "a")
        XCTAssertEqual(down.exitNodes, [])
    }

    func testStoreSavesOnlyChanges() {
        let suite = "TopShelfCardsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertNil(TopShelfStateStore.load(from: defaults))
        let value = state(.connected, exitNodes: ["a"], selected: "a", last: "a")
        XCTAssertTrue(TopShelfStateStore.save(value, to: defaults))
        XCTAssertFalse(TopShelfStateStore.save(value, to: defaults))
        XCTAssertEqual(TopShelfStateStore.load(from: defaults), value)
        XCTAssertTrue(TopShelfStateStore.save(state(.disconnected, last: "a"), to: defaults))
        XCTAssertFalse(TopShelfStateStore.save(value, to: nil))
    }
}
