import XCTest

@testable import VitaBuddyCore

final class RouteTests: XCTestCase {
    private let size = CGSize(width: 200, height: 300)
    private let screen = CGRect(x: -1000, y: 200, width: 1000, height: 800)
    /// Without a Dock of 70 and a menu bar of 30.
    private let usable = CGRect(x: -1000, y: 270, width: 1000, height: 700)

    private func route(_ stop: StopPosition) -> Route {
        Route(screen: screen, usable: usable, size: size, stopAt: stop)
    }

    func testStopsAtTheChosenSpotFromEveryEdge() {
        let spots: [(StopPosition, CGFloat, CGFloat)] = [
            (.left, -1000, 270), (.right, -200, 270), (.bottom, -600, 270),
            (.top, -600, 670), (.centre, -600, 470),
        ]
        for edge in ScreenEdge.allCases {
            for (stop, x, y) in spots {
                let placement = route(stop).placement(edge: edge, progress: 1)
                XCTAssertEqual(placement.window, CGRect(x: x, y: y, width: 200, height: 300), "\(stop)")
                XCTAssertEqual(placement.contentOrigin, .zero)
            }
        }
    }

    func testFromTheTopToTheCentreAndOutToTheRight() {
        let route = route(.centre)
        let stop = route.placement(edge: .top, progress: 1).window
        // Never lower than the centre on the way in, and level on the way out.
        for step in 1...100 {
            let progress = Double(step) / 100
            XCTAssertGreaterThanOrEqual(
                route.placement(edge: .top, progress: progress).window.minY,
                stop.minY
            )
            XCTAssertEqual(route.placement(edge: .right, progress: progress).window.minY, stop.minY)
        }
    }

    func testStaysPutWhenItStopsAtTheSameEdge() {
        for (edge, stop) in [
            (ScreenEdge.left, StopPosition.left), (.right, .right), (.top, .top), (.bottom, .bottom),
        ] {
            XCTAssertTrue(stop.isAt(edge))
            let route = route(stop)
            XCTAssertEqual(
                route.placement(edge: edge, progress: 0),
                route.placement(edge: edge, progress: 1),
                "\(edge)"
            )
        }
        XCTAssertFalse(ScreenEdge.allCases.contains(where: StopPosition.centre.isAt))
        XCTAssertFalse(StopPosition.right.isAt(.left))
    }

    func testStartsOutOfSightAndNeverLeavesTheScreen() {
        for edge in ScreenEdge.allCases {
            for stop in StopPosition.allCases where !stop.isAt(edge) {
                XCTAssertTrue(route(stop).placement(edge: edge, progress: 0).isEmpty, "\(edge)")
                for step in 1...100 {
                    let window = route(stop).placement(edge: edge, progress: Double(step) / 100).window
                    XCTAssertTrue(screen.contains(window), "\(edge) \(window)")
                }
            }
        }
    }

    func testContentShiftsWhileItIsCutOnTheLeftOrBottom() {
        // A quarter of the way from x -1200 to -600 is -1050, so 50 are cut.
        let left = route(.bottom).placement(edge: .left, progress: 0.25)
        XCTAssertEqual(left.window, CGRect(x: -1000, y: 270, width: 150, height: 300))
        XCTAssertEqual(left.contentOrigin, CGPoint(x: -50, y: 0))
        let right = route(.bottom).placement(edge: .right, progress: 0.25)
        XCTAssertEqual(right.contentOrigin, .zero)
        let bottom = route(.left).placement(edge: .bottom, progress: 0.5)
        XCTAssertLessThan(bottom.contentOrigin.y, 0)
        XCTAssertEqual(bottom.window.minY, screen.minY)
    }

    func testLongWalksTakeLongerWithinReason() {
        XCTAssertGreaterThan(
            route(.left).duration(edge: .right, speed: .natural),
            route(.bottom).duration(edge: .right, speed: .natural)
        )
        let huge = CGRect(x: 0, y: 0, width: 9000, height: 800)
        let far = Route(screen: huge, usable: huge, size: size, stopAt: .left)
        XCTAssertEqual(far.duration(edge: .right, speed: .natural), 7)
    }

    func testSpeedChangesEveryWalkByTheSameShare() {
        let huge = CGRect(x: 0, y: 0, width: 9000, height: 800)
        let far = Route(screen: huge, usable: huge, size: size, stopAt: .left)
        for route in [route(.left), route(.bottom), far] {
            let natural = route.duration(edge: .right, speed: .natural)
            XCTAssertEqual(route.duration(edge: .right, speed: .quick), natural / 1.6, accuracy: 0.001)
            XCTAssertEqual(route.duration(edge: .right, speed: .relaxed), natural / 0.65, accuracy: 0.001)
        }
    }

    func testStaysOnANarrowScreen() {
        let narrow = CGRect(x: 0, y: 0, width: 150, height: 800)
        let stop = Route(screen: narrow, usable: narrow, size: size, stopAt: .left)
            .placement(edge: .left, progress: 1)
        XCTAssertEqual(stop.window, CGRect(x: 0, y: 0, width: 150, height: 300))
    }

    func testRandomEdgeUsesEverySide() {
        var generator = SystemRandomNumberGenerator()
        let edges = Set((0..<200).map { _ in EdgeChoice.random.resolved(using: &generator) })
        XCTAssertEqual(edges, Set(ScreenEdge.allCases))
        XCTAssertEqual(EdgeChoice.top.resolved(using: &generator), .top)
    }
}
