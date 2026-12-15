//
//  ExitNodeRequestTests.swift
//  NetBirdTests
//

import XCTest
@testable import NetBird

final class ExitNodeRequestTests: XCTestCase {

    func testRequestsWaitForTheRoutes() {
        XCTAssertEqual(ExitNodeRequest.use(name: "a").resolve(exitNodes: [], selected: nil), .wait)
        XCTAssertEqual(ExitNodeRequest.stop.resolve(exitNodes: [], selected: nil), .wait)
    }

    func testUseSelectsAKnownNode() {
        XCTAssertEqual(ExitNodeRequest.use(name: "a").resolve(exitNodes: ["a", "b"], selected: nil), .select(name: "a"))
        XCTAssertEqual(ExitNodeRequest.use(name: "a").resolve(exitNodes: ["a", "b"], selected: "b"), .select(name: "a"))
    }

    func testUseOfTheNodeInUseOrAnUnknownNodeIsDone() {
        XCTAssertEqual(ExitNodeRequest.use(name: "a").resolve(exitNodes: ["a"], selected: "a"), .done)
        XCTAssertEqual(ExitNodeRequest.use(name: "gone").resolve(exitNodes: ["a"], selected: nil), .done)
    }

    func testStopClearsOnlyANodeInUse() {
        XCTAssertEqual(ExitNodeRequest.stop.resolve(exitNodes: ["a"], selected: "a"), .deselect)
        XCTAssertEqual(ExitNodeRequest.stop.resolve(exitNodes: ["a"], selected: nil), .done)
    }
}
