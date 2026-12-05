import XCTest
@testable import GForce

final class ScoreStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "GForceTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testSubmitRanksHighestFirst() {
        let store = ScoreStore(defaults: defaults)
        XCTAssertEqual(store.submit(2.0), 1)
        XCTAssertEqual(store.submit(5.0), 1)
        XCTAssertEqual(store.submit(3.0), 2)
        XCTAssertEqual(store.entries.map(\.g), [5.0, 3.0, 2.0])
    }

    func testBoardIsCappedAndLowScoresMissOut() {
        let store = ScoreStore(defaults: defaults, maxEntries: 3)
        store.submit(4)
        store.submit(5)
        store.submit(6)
        XCTAssertNil(store.submit(1))
        XCTAssertEqual(store.submit(4.5), 3)
        XCTAssertEqual(store.entries.map(\.g), [6, 5, 4.5])
    }

    func testRecordOnlyGoesUp() {
        let store = ScoreStore(defaults: defaults)
        XCTAssertTrue(store.updateRecord(3))
        XCTAssertFalse(store.updateRecord(2))
        XCTAssertFalse(store.updateRecord(3))
        XCTAssertTrue(store.updateRecord(3.1))
        XCTAssertEqual(store.record, 3.1)
    }

    func testSubmitAlsoBumpsRecord() {
        let store = ScoreStore(defaults: defaults)
        store.submit(6.2)
        XCTAssertEqual(store.record, 6.2)
    }

    func testScoresSurviveRelaunch() {
        let first = ScoreStore(defaults: defaults)
        first.submit(4.2)
        first.updateRecord(7.7)

        let second = ScoreStore(defaults: defaults)
        XCTAssertEqual(second.entries.map(\.g), [4.2])
        XCTAssertEqual(second.record, 7.7)
    }

    func testClearWipesEverything() {
        let store = ScoreStore(defaults: defaults)
        store.submit(4)
        store.clear()
        XCTAssertTrue(store.entries.isEmpty)
        XCTAssertEqual(store.record, 0)
        XCTAssertTrue(ScoreStore(defaults: defaults).entries.isEmpty)
    }
}
