import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// A public repository read anonymously: events from the REST timeline, reviews and comments from their REST records, no
/// body revisions, no viewer, force pushes with no replaced head, and one `anonymous` gap naming the four unread records.
final class AnonymousTests: XCTestCase {
    var build: Built.Build!

    override func setUp() async throws { build = try await Built.shared.build("anonymous") }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }

    func testItBuildsFromTheRESTRecords() throws {
        let trail = build.trail
        XCTAssertEqual(trail.index.pull.read, PRRead(readAs: .anonymous, user: nil, visibility: .public))
        XCTAssertNil(trail.index.pull.viewer)
        XCTAssertEqual(trail.steps.filter { $0.value.kind == .review }.count, 4, "reviews from reviews.json")
        XCTAssertEqual(trail.steps.filter { $0.value.kind == .comment }.count, 1, "comments from issue-comments.json")
        XCTAssertEqual(trail.steps.filter { $0.value.kind == .body }.count, 0, "no body step after the first")
        XCTAssertEqual(trail.stepRows.suffix(3), ["26 merged", "27 closed", "28 branch-deleted"])
    }

    func testForcePushesHaveNoReplacedHeadAndOneGapNamesTheUnreadRecords() throws {
        let trail = build.trail
        let pushes = trail.steps.map(\.value).filter { $0.kind == .forcePush }
        XCTAssertEqual(pushes.map(\.id), [5, 16])
        XCTAssertEqual(trail.index.iterations.map(\.head), [nil, nil, String(build.bench.fixture.sha("b6").prefix(7))])
        let anonymous = trail.index.gaps.filter { $0.kind == .anonymous }
        XCTAssertEqual(anonymous.count, 1)
        XCTAssertEqual(Set(anonymous[0].records ?? []), [.header, .timeline, .threads, .edits])
        XCTAssertEqual(anonymous[0].steps, [5, 16])
        XCTAssertFalse(trail.index.gaps.contains { $0.kind == .unserved || $0.kind == .lost })
    }

    func testThreadsAreOutdatedByPositionWithNoResolution() throws {
        let threads = build.trail.decisions.map(\.value).filter { $0.kind == .thread }
        XCTAssertEqual(threads.count, 3)
        for thread in threads {
            XCTAssertFalse(thread.outcome.contains { $0.fact == .resolved || $0.fact == .open }, "decision \(thread.id)")
        }
        XCTAssertTrue(threads[0].outcome.contains { $0.fact == .outdated }, "T1's root has `position` null")
        XCTAssertEqual(build.trail.index.gaps.first { $0.kind == .anonymous }?.decisions, threads.map(\.id))
        XCTAssertEqual(build.trail.index.pull.closes.map(\.basis), [.linked], "only linked closes from connected steps")
    }
}
