import XCTest
@testable import GForce

final class GForceMathTests: XCTestCase {
    func testPhoneAtRestReadsOneG() {
        let g = GForce.total(gravity: Vector3(x: 0, y: -1, z: 0), userAcceleration: .zero)
        XCTAssertEqual(g, 1, accuracy: 1e-9)
    }

    func testTotalCombinesGravityAndMotion() {
        let g = GForce.total(
            gravity: Vector3(x: 0, y: 0, z: -1),
            userAcceleration: Vector3(x: 3, y: 0, z: -3)
        )
        XCTAssertEqual(g, 5, accuracy: 1e-9) // |(3, 0, -4)| = 5
    }

    func testFreeFallReadsZero() {
        let g = GForce.total(gravity: Vector3(x: 0, y: -1, z: 0), userAcceleration: Vector3(x: 0, y: 1, z: 0))
        XCTAssertEqual(g, 0, accuracy: 1e-9)
    }

    func testRatingThresholds() {
        XCTAssertEqual(GRating(g: 0), .couch)
        XCTAssertEqual(GRating(g: 1.49), .couch)
        XCTAssertEqual(GRating(g: 1.5), .rollerCoaster)
        XCTAssertEqual(GRating(g: 3), .f1)
        XCTAssertEqual(GRating(g: 5), .fighterPilot)
        XCTAssertEqual(GRating(g: 8), .blackout)
        XCTAssertEqual(GRating(g: 15), .blackout)
    }

    func testRatingCopyHasNoEmDashes() {
        for rating in GRating.allCases {
            XCTAssertFalse(rating.title.contains("\u{2014}"))
            XCTAssertFalse(rating.blurb.contains("\u{2014}"))
        }
    }

    func testPeakTrackerKeepsHighest() {
        var tracker = PeakTracker()
        XCTAssertTrue(tracker.record(1.2))
        XCTAssertTrue(tracker.record(3.4))
        XCTAssertFalse(tracker.record(2.0))
        XCTAssertFalse(tracker.record(3.4))
        XCTAssertEqual(tracker.peak, 3.4)
        tracker.reset()
        XCTAssertEqual(tracker.peak, 0)
    }

    func testRollingBufferDropsOldest() {
        var buffer = RollingBuffer(capacity: 3)
        [1, 2, 3, 4, 5].forEach { buffer.append(Double($0)) }
        XCTAssertEqual(buffer.values, [3, 4, 5])
    }

    func testRoundIgnoresCountdownThenTracksPeak() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        var round = Round()
        round.start(at: t0)
        XCTAssertTrue(round.isActive)

        // Swings during the countdown don't count.
        XCTAssertNil(round.tick(g: 9, at: t0.addingTimeInterval(1)))
        XCTAssertEqual(round.peak, 0)

        let liveStart = t0.addingTimeInterval(Round.countdownLength)
        XCTAssertNil(round.tick(g: 2, at: liveStart))
        XCTAssertEqual(round.phase, .live(until: liveStart.addingTimeInterval(Round.liveLength)))
        XCTAssertNil(round.tick(g: 4.5, at: liveStart.addingTimeInterval(1)))
        XCTAssertNil(round.tick(g: 3, at: liveStart.addingTimeInterval(2)))

        let result = round.tick(g: 7, at: liveStart.addingTimeInterval(Round.liveLength))
        XCTAssertEqual(result, 4.5)
        XCTAssertEqual(round.phase, .done(peak: 4.5))
        XCTAssertFalse(round.isActive)

        // Finished rounds only report once.
        XCTAssertNil(round.tick(g: 10, at: liveStart.addingTimeInterval(10)))
    }

    func testRoundCancel() {
        var round = Round()
        round.start(at: Date())
        round.cancel()
        XCTAssertEqual(round.phase, .idle)
        XCTAssertFalse(round.isActive)
    }
}
