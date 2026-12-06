import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The same records give the same bytes and the same id on every build; a second build in one folder reuses the kept git
/// layer; new records give a new id, and the old one still reads.
final class DeterminismTests: XCTestCase {
    var benches: [Bench] = []

    override func tearDown() {
        for bench in benches { XCTAssertEqual(bench.tripwire.tripped, "", "prreview ran gh or curl") }
    }

    func testTwoFreshFoldersGiveByteIdenticalPagesAndOneId() async throws {
        let one = try await Built.shared.build()
        let two = try await Built.shared.build("base", url: "harbor/tidebook#7")
        benches += [one.bench, two.bench]
        XCTAssertNotEqual(one.bench.support, two.bench.support)
        XCTAssertEqual(one.trail.id, two.trail.id)
        XCTAssertEqual(CanonicalJSON.data(one.page), CanonicalJSON.data(two.page))
        XCTAssertEqual(CanonicalJSON.data(one.trail), CanonicalJSON.data(two.trail))
    }

    func testASecondBuildInOneFolderCallsHistoryOnceAndRunsNoRewriteReadsThenNewRecordsGiveANewId() async throws {
        let bench = try Bench()
        benches.append(bench)
        let first = try await bench.call(PRReviewRequest(url: Bench.pull))
        bench.log.clear()
        let calls = bench.reading.calls.count
        let second = try await bench.call(PRReviewRequest(url: Bench.pull))
        XCTAssertEqual(Array(bench.reading.calls.dropFirst(calls)), ["history", "runs 9002"])
        let lines = bench.log.lines
        XCTAssertFalse(lines.contains { $0.contains(" blame ") || $0.contains(" range-diff ") || $0.contains(" patch-id") }, lines.joined(separator: "\n"))
        XCTAssertEqual(CanonicalJSON.data(first), CanonicalJSON.data(second))
        XCTAssertEqual(try TrailStore(support: bench.support).index().trails.count, 1, "a digest already kept writes nothing new")

        bench.reading.variant = "new-comment"
        let third = try await bench.call(PRReviewRequest(url: Bench.pull))
        XCTAssertNotEqual(third.trail?.id, first.trail?.id)
        XCTAssertEqual(third.trail?.counts.steps, 31)
        let old = try await bench.call(PRReviewRequest(action: .trail, trail: first.trail?.id))
        XCTAssertEqual(CanonicalJSON.data(old), CanonicalJSON.data(first), "the old id still reads")
        let newest = try await bench.call(PRReviewRequest(action: .step, url: Bench.pull, step: 31))
        XCTAssertEqual(newest.trail?.id, third.trail?.id, "a link reads the newest trail kept")
        XCTAssertEqual(try TrailStore(support: bench.support).index().trails.count, 2)
    }
}
