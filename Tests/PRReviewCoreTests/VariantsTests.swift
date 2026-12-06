import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The recorded variants that change one fact: a status from another service, an edit deleted, an author whose account is
/// gone, a commit list cut short, a head that moved during the reads. Each gives its gap, and nothing else changes.
final class VariantsTests: XCTestCase {
    var benches: [Bench] = []

    override func tearDown() {
        for bench in benches { XCTAssertEqual(bench.tripwire.tripped, "", "prreview ran gh or curl") }
    }

    func built(_ variant: String) async throws -> Built.Build {
        let build = try await Built.shared.build(variant)
        benches.append(build.bench)
        return build
    }

    func testAStatusFromAnotherServiceIsNotActionsAndItsStretchIsFailing() async throws {
        let build = try await built("status-other-service")
        let gap = try XCTUnwrap(build.trail.index.gaps.first { $0.kind == .notActions })
        XCTAssertEqual(gap.said, "deploy/preview")
        let failing = try XCTUnwrap(build.trail.decisions.map(\.value).first { $0.kind == .checks && $0.outcome.contains { $0.fact == .failing } })
        XCTAssertEqual(gap.decisions, [failing.id])
        XCTAssertEqual(build.bench.reading.calls, ["history", "runs 9002"], "no run is asked for a check that is not an Actions run")
    }

    func testADeletedEditAndAGhostAuthorNameTheirStep() async throws {
        let deleted = try await built("deleted-edit")
        XCTAssertEqual(deleted.trail.index.gaps.first { $0.kind == .deletedEdit }?.steps, [18])
        XCTAssertEqual(deleted.trail.steps[17].gaps.map(\.kind), [.deletedEdit])
        let ghost = try await built("ghost-author")
        XCTAssertEqual(ghost.trail.index.gaps.first { $0.kind == .ghost }?.steps, [18])
        XCTAssertNil(ghost.trail.step(18).by)
    }

    func testACommitListCutShortAndAHeadThatMovedAreSaid() async throws {
        let truncated = try await built("fifty-commits-truncated")
        let cut = try XCTUnwrap(truncated.trail.index.gaps.first { $0.kind == .truncated })
        XCTAssertEqual(cut.said, "commits: 7 of 50")
        let moved = try await built("moved")
        let gap = try XCTUnwrap(moved.trail.index.gaps.first { $0.kind == .moved })
        XCTAssertTrue(gap.said?.contains("timeline 2222222222222222222222222222222222222222") == true, gap.said ?? "")
    }
}
