import XCTest

@testable import VitaBuddyCore

final class BuddyDirectorTests: XCTestCase {
    private var director = BuddyDirector(timing: .init(walk: 2, reaction: 1, answerTimeout: 10))

    private func walkToQuestion() {
        director.summon()
        director.advance(by: 2)
    }

    func testStartsHiddenAndStaysHiddenOverTime() {
        director.advance(by: 100)
        XCTAssertEqual(director.phase, .hidden)
    }

    func testYesMakesBuddyHappyThenItLeaves() {
        walkToQuestion()
        XCTAssertEqual(director.phase, .asking)
        XCTAssertTrue(director.answer(.yes))
        XCTAssertEqual(director.phase, .reacting(.happy))
        director.advance(by: 1)
        XCTAssertEqual(director.phase, .walkingOut(.happy))
        director.advance(by: 2)
        XCTAssertEqual(director.phase, .hidden)
    }

    func testNoMakesBuddySadThenItLeaves() {
        walkToQuestion()
        XCTAssertTrue(director.answer(.no))
        XCTAssertEqual(director.phase, .reacting(.sad))
        director.advance(by: 1)
        XCTAssertEqual(director.phase, .walkingOut(.sad))
    }

    func testLeavesWithoutReactingWhenNobodyAnswers() {
        walkToQuestion()
        director.advance(by: 9.9)
        XCTAssertEqual(director.phase, .asking)
        director.advance(by: 0.1)
        XCTAssertEqual(director.phase, .walkingOut(.neutral))
    }

    func testSecondSummonDuringVisitIsIgnored() {
        walkToQuestion()
        XCTAssertFalse(director.summon())
        XCTAssertEqual(director.phase, .asking)
    }

    func testAnswerOnlyCountsWhileAsking() {
        XCTAssertFalse(director.answer(.yes))
        director.summon()
        XCTAssertFalse(director.answer(.yes))
        director.advance(by: 2)
        XCTAssertTrue(director.answer(.no))
        XCTAssertFalse(director.answer(.yes))
        XCTAssertEqual(director.phase, .reacting(.sad))
    }

    func testLongGapDoesNotSkipTheQuestion() {
        director.summon()
        director.advance(by: 3600)
        XCTAssertEqual(director.phase, .asking)
    }

    func testWalkProgressGoesInAndBackOut() {
        XCTAssertEqual(director.walkProgress, 0)
        director.summon()
        director.advance(by: 1)
        XCTAssertEqual(director.walkProgress, 0.5)
        director.advance(by: 1)
        XCTAssertEqual(director.walkProgress, 1)
        director.answer(.yes)
        director.advance(by: 1)
        XCTAssertEqual(director.walkProgress, 1)
        director.advance(by: 1.5)
        XCTAssertEqual(director.walkProgress, 0.25)
    }

    func testLaterGetsACalmReplyThenLeaves() {
        walkToQuestion()
        XCTAssertTrue(director.answer(.later))
        XCTAssertEqual(director.phase, .reacting(.neutral))
        director.advance(by: 1)
        XCTAssertEqual(director.phase, .walkingOut(.neutral))
    }

    func testWalkingInAndOutCanTakeDifferentTimes() {
        var timing = BuddyDirector.Timing(walk: 2, reaction: 1, answerTimeout: 10)
        timing.walkOut = 8
        director.summon(timing: timing)
        director.advance(by: 2)
        director.answer(.yes)
        director.advance(by: 1)
        director.advance(by: 2)
        XCTAssertEqual(director.walkProgress, 0.75)
        XCTAssertEqual(director.phase, .walkingOut(.happy))
    }

    func testLeavingEarlyTurnsAroundOnTheSpot() {
        var director = BuddyDirector(timing: .init(walk: 4))
        XCTAssertFalse(director.leave())
        director.summon()
        director.advance(by: 1)
        XCTAssertTrue(director.leave())
        XCTAssertEqual(director.phase, .walkingOut(.neutral))
        XCTAssertEqual(director.walkProgress, 0.25, accuracy: 0.001)
        XCTAssertFalse(director.leave())
    }

    func testAnsweredVisitFinishesItsReaction() {
        var director = BuddyDirector(timing: .init(walk: 1))
        director.summon()
        director.advance(by: 1)
        director.answer(.yes)
        XCTAssertFalse(director.leave())
        XCTAssertEqual(director.phase, .reacting(.happy))
    }
}
