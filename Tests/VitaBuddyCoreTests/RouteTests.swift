import XCTest

@testable import VitaBuddyCore

final class RouteTests: XCTestCase {
    private let size = CGSize(width: 200, height: 300)
    private let screen = CGRect(x: -1000, y: 200, width: 1000, height: 800)

    private func route(_ stop: StopPosition) -> Route {
        Route(screen: screen, groundY: 270, size: size, stopAt: stop)
    }

    func testStopsAtTheChosenSpotFromEveryEdge() {
        for edge in ScreenEdge.allCases {
            for (stop, x) in [(StopPosition.left, -800.0), (.centre, -600), (.right, -400)] {
                let placement = route(stop).placement(edge: edge, progress: 1)
                XCTAssertEqual(placement.window, CGRect(x: x, y: 270, width: 200, height: 300))
                XCTAssertEqual(placement.contentOrigin, .zero)
            }
        }
    }

    func testStartsOutOfSightAndNeverLeavesTheScreen() {
        for edge in ScreenEdge.allCases {
            XCTAssertTrue(route(.right).placement(edge: edge, progress: 0).isEmpty, "\(edge)")
            for step in 1...100 {
                let window = route(.right).placement(edge: edge, progress: Double(step) / 100).window
                XCTAssertTrue(screen.contains(window), "\(edge) \(window)")
            }
        }
    }

    func testContentShiftsWhileItIsCutOnTheLeftOrBottom() {
        // Halfway from x -1200 to -800 is -1000; a quarter is -1100, so 100 are cut.
        let left = route(.left).placement(edge: .left, progress: 0.25)
        XCTAssertEqual(left.window, CGRect(x: -1000, y: 270, width: 100, height: 300))
        XCTAssertEqual(left.contentOrigin, CGPoint(x: -100, y: 0))
        let right = route(.right).placement(edge: .right, progress: 0.25)
        XCTAssertEqual(right.contentOrigin, .zero)
        let bottom = route(.left).placement(edge: .bottom, progress: 0.5)
        XCTAssertLessThan(bottom.contentOrigin.y, 0)
        XCTAssertEqual(bottom.window.minY, screen.minY)
    }

    func testLongWalksTakeLongerWithinReason() {
        XCTAssertGreaterThan(
            route(.left).duration(edge: .right, speed: .natural),
            route(.right).duration(edge: .right, speed: .natural)
        )
        let huge = CGRect(x: 0, y: 0, width: 9000, height: 800)
        let far = Route(screen: huge, groundY: 0, size: size, stopAt: .left)
        XCTAssertEqual(far.duration(edge: .right, speed: .natural), 7)
    }

    func testSpeedChangesEveryWalkByTheSameShare() {
        let huge = CGRect(x: 0, y: 0, width: 9000, height: 800)
        let far = Route(screen: huge, groundY: 0, size: size, stopAt: .left)
        for route in [route(.left), route(.right), far] {
            let natural = route.duration(edge: .right, speed: .natural)
            XCTAssertEqual(route.duration(edge: .right, speed: .quick), natural / 1.6, accuracy: 0.001)
            XCTAssertEqual(route.duration(edge: .right, speed: .relaxed), natural / 0.65, accuracy: 0.001)
        }
    }

    func testStaysOnAScreenNarrowerThanTheInset() {
        let narrow = CGRect(x: 0, y: 0, width: 210, height: 800)
        let stop = Route(screen: narrow, groundY: 0, size: size, stopAt: .left)
            .placement(edge: .left, progress: 1)
        XCTAssertEqual(stop.window.width, 200)
    }

    func testRandomEdgeUsesEverySide() {
        var generator = SystemRandomNumberGenerator()
        let edges = Set((0..<200).map { _ in EdgeChoice.random.resolved(using: &generator) })
        XCTAssertEqual(edges, Set(ScreenEdge.allCases))
        XCTAssertEqual(EdgeChoice.top.resolved(using: &generator), .top)
    }
}
