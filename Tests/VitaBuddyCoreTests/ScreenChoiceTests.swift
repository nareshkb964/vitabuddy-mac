import XCTest

@testable import VitaBuddyCore

final class ScreenChoiceTests: XCTestCase {
    private let laptop = Display(id: "A", name: "Built-in")
    private let desk = Display(id: "B", name: "Desk")
    private let wall = Display(id: "C", name: "Wall")
    private var connected: [Display] { [laptop, desk] }

    func testEachChoice() {
        XCTAssertEqual(ScreenChoice.active.displays(from: connected, active: desk), [desk])
        XCTAssertEqual(ScreenChoice.main.displays(from: connected, active: desk), [laptop])
        XCTAssertEqual(ScreenChoice.all.displays(from: connected, active: desk), connected)
        XCTAssertEqual(ScreenChoice.display(desk).displays(from: connected, active: laptop), [desk])
    }

    func testUnpluggedDisplayIsReplacedByTheScreenInUse() {
        XCTAssertEqual(ScreenChoice.display(wall).displays(from: connected, active: desk), [desk])
        XCTAssertEqual(ScreenChoice.display(wall).missing(from: connected), wall)
        XCTAssertNil(ScreenChoice.display(desk).missing(from: connected))
        XCTAssertNil(ScreenChoice.all.missing(from: connected))
    }

    func testRenamedDisplayIsStillFound() {
        let old = ScreenChoice.display(Display(id: "B", name: "Old name"))
        XCTAssertEqual(old.displays(from: connected, active: laptop), [desk])
        XCTAssertNil(old.missing(from: connected))
    }

    func testMainScreenWhenNoneIsKnownToBeInUse() {
        XCTAssertEqual(ScreenChoice.active.displays(from: connected, active: nil), [laptop])
        XCTAssertEqual(ScreenChoice.active.displays(from: [], active: nil), [])
    }

    func testChoiceSurvivesSaving() throws {
        for choice in [ScreenChoice.active, .main, .all, .display(desk)] {
            let data = try JSONEncoder().encode(choice)
            XCTAssertEqual(try JSONDecoder().decode(ScreenChoice.self, from: data), choice)
        }
    }

    // MARK: - Walking on several screens at once

    private func route(width: Double) -> Route {
        let frame = CGRect(x: 0, y: 0, width: width, height: 800)
        return Route(screen: frame, usable: frame, size: CGSize(width: 280, height: 300), stopAt: .bottom)
    }

    func testAllScreensArriveTogetherAtTheirOwnPace() {
        let (small, large) = (route(width: 800), route(width: 1600))
        let routes = [small, large]
        XCTAssertEqual(large.progress(edge: .right, overall: 0.3, among: routes), 0.3, accuracy: 0.001)
        // The way is about half as long, so it sets out later.
        XCTAssertEqual(small.progress(edge: .right, overall: 0.3, among: routes), 0)
        for route in routes {
            XCTAssertEqual(route.progress(edge: .right, overall: 1, among: routes), 1)
            XCTAssertEqual(route.progress(edge: .right, overall: 0, among: routes), 0)
        }
        // The same distance from the stop on both, so the same pace.
        func x(_ route: Route) -> Double {
            route.placement(
                edge: .left,
                progress: route.progress(edge: .left, overall: 0.8, among: routes)
            ).window.minX
        }
        XCTAssertEqual(800 / 2 - x(small), 1600 / 2 - x(large), accuracy: 0.001)
    }

    func testOneScreenAloneIsUnchanged() {
        let only = route(width: 1000)
        XCTAssertEqual(only.progress(edge: .left, overall: 0.4, among: [only]), 0.4, accuracy: 0.001)
    }
}
