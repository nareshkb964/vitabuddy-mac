import XCTest

@testable import VitaBuddyCore

final class WalkPathTests: XCTestCase {
    private let size = CGSize(width: 200, height: 300)

    func testWalksFromRightEdgeToAskingSpot() {
        let path = WalkPath(screen: CGRect(x: 0, y: 0, width: 1000, height: 800), groundY: 70, size: size)
        XCTAssertEqual(path.frame(at: 0), CGRect(x: 1000, y: 70, width: 0, height: 300))
        XCTAssertEqual(path.frame(at: 1), CGRect(x: 600, y: 70, width: 200, height: 300))
    }

    func testNeverCrossesOntoADisplayToTheRight() {
        let screen = CGRect(x: -1000, y: 200, width: 1000, height: 800)
        let path = WalkPath(screen: screen, groundY: 200, size: size)
        for step in 0...100 {
            let frame = path.frame(at: Double(step) / 100)
            XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
            XCTAssertGreaterThanOrEqual(frame.minX, screen.minX)
        }
    }

    func testProgressOutsideRangeIsClamped() {
        let path = WalkPath(screen: CGRect(x: 0, y: 0, width: 1000, height: 800), groundY: 0, size: size)
        XCTAssertEqual(path.frame(at: -1), path.frame(at: 0))
        XCTAssertEqual(path.frame(at: 2), path.frame(at: 1))
    }
}
