import XCTest

@testable import VitaBuddyCore

final class WalkStepTests: XCTestCase {
    func testEachPictureIsShownAloneWithItsLegsWideOpen() {
        let first = WalkStep(phase: 0)
        XCTAssertEqual([first.width, first.firstOpacity, first.secondOpacity], [1, 1, 0])
        let second = WalkStep(phase: .pi)
        XCTAssertEqual([second.width, second.firstOpacity, second.secondOpacity], [1, 0, 1])
    }

    func testPicturesSwapWhileTheLegsAreClosed() {
        let passing = WalkStep(phase: .pi / 2)
        XCTAssertEqual(passing.width, WalkStep.narrowest, accuracy: 0.001)
        XCTAssertEqual(passing.firstOpacity, 1, accuracy: 0.001)
        XCTAssertEqual(passing.secondOpacity, 1, accuracy: 0.001)
    }

    func testNothingJumpsAndTheBodyIsAlwaysSolid() {
        var last = WalkStep(phase: 0)
        for phase in stride(from: 0.01, through: 4 * Double.pi, by: 0.01) {
            let step = WalkStep(phase: phase)
            XCTAssertEqual(max(step.firstOpacity, step.secondOpacity), 1)
            XCTAssertEqual(step.width, last.width, accuracy: 0.02)
            XCTAssertEqual(step.firstOpacity, last.firstOpacity, accuracy: 0.06)
            XCTAssertEqual(step.secondOpacity, last.secondOpacity, accuracy: 0.06)
            last = step
        }
    }
}
