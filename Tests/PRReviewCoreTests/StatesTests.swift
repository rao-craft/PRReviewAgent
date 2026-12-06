import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// Every state a pull request ends in reads the same way, by its link: open, draft, closed without merge, merged three ways
/// or by a method not told, reopened, with the head fork or the base branch gone. None needs `refs/pull/<N>/merge`.
final class StatesTests: XCTestCase {
    var benches: [Bench] = []

    override func tearDown() {
        for bench in benches { XCTAssertEqual(bench.tripwire.tripped, "", "prreview ran gh or curl") }
    }

    func built(_ variant: String, url: String = Bench.pull) async throws -> Built.Build {
        let build = try await Built.shared.build(variant, url: url)
        benches.append(build.bench)
        XCTAssertFalse(build.lines.contains { $0.contains("refs/pull/") }, "\(variant): prreview reads refs/history/7/…, never refs/pull/")
        XCTAssertEqual(build.bench.reading.calls.first, "history")
        return build
    }

    func testAClosedUnmergedPullRequestByItsLinkWithItsHeadBranchDeleted() async throws {
        let url = "https://github.com/harbor/tidebook/pull/7/files#discussion_r101"
        let build = try await built("closed-unmerged", url: url)
        let pull = build.trail.index.pull
        XCTAssertEqual(pull.state, .closed)
        XCTAssertEqual(pull.ended?.how, .closed)
        XCTAssertEqual(pull.ended?.by, "dev-two")
        XCTAssertNil(pull.ended?.commit)
        XCTAssertEqual(pull.branch, "batch-reads")
        XCTAssertEqual(build.trail.stepRows.suffix(2), ["28 closed", "29 branch-deleted"])
        XCTAssertFalse(build.trail.steps.contains { $0.value.kind == .merged })
        XCTAssertEqual(build.trail.decisionRows.last, "end closed: closed approved-before-head open")
        XCTAssertEqual(build.trail.index.files, ["README.md", "src/entries.swift", "src/reader.swift"], "a closed PR's final diff is its last head's")
        XCTAssertEqual(build.page.focus?.decision, 3, "the link's fragment lands on T1")
        XCTAssertEqual(build.page.focus?.link, "/files#discussion_r101")
        XCTAssertEqual(build.trail.decisions.count, 17)
    }

    func testMergedThreeWaysAndByAMethodNotTold() async throws {
        let rows: [(String, EndHow)] = [("base", .squashed), ("merge-commit", .merged), ("rebase-merge", .rebased), ("merged-unknown", .unknown)]
        for (variant, how) in rows {
            let build = try await built(variant)
            XCTAssertEqual(build.trail.index.pull.state, .merged, variant)
            XCTAssertEqual(build.trail.index.pull.ended?.how, how, variant)
            XCTAssertEqual(build.trail.index.pull.ended?.commit, String(build.bench.fixture.sha("s1").prefix(7)), variant)
            XCTAssertEqual(build.trail.decisionRows.last, "end merged: \(how.rawValue) approved-before-head open", variant)
            XCTAssertEqual(build.trail.index.gaps.contains { $0.kind == .mergeUnknown }, how == .unknown, variant)
        }
    }

    func testOpenAndDraftHaveNoEnd() async throws {
        let open = try await built("open")
        XCTAssertEqual(open.trail.index.pull.state, .open)
        XCTAssertNil(open.trail.index.pull.ended)
        XCTAssertFalse(open.trail.decisions.contains { $0.value.kind == .end })
        XCTAssertEqual(open.trail.steps.last?.value.kind, .body)
        let draft = try await built("draft-open")
        XCTAssertEqual(draft.trail.index.pull.state, .open)
        XCTAssertTrue(draft.trail.index.pull.draft)
        XCTAssertFalse(draft.trail.steps.contains { $0.value.kind == .ready })
    }

    func testReopenedHasItsClosedAndReopenedSteps() async throws {
        let build = try await built("reopened")
        XCTAssertEqual(build.trail.index.pull.state, .open)
        XCTAssertEqual(build.trail.stepRows.suffix(2), ["28 closed", "29 reopened"])
        XCTAssertNil(build.trail.index.pull.ended)
    }

    func testAGoneForkOrBaseBranchMissesNothing() async throws {
        let base = try await built("base")
        for variant in ["fork-deleted", "base-deleted"] {
            let build = try await built(variant)
            XCTAssertEqual(build.trail.stepRows, base.trail.stepRows, variant)
            XCTAssertEqual(build.trail.decisionRows, base.trail.decisionRows, variant)
            XCTAssertEqual(build.trail.index.gaps.map(\.kind), base.trail.index.gaps.map(\.kind), variant)
            XCTAssertEqual(build.trail.index.files, base.trail.index.files, variant)
            XCTAssertEqual(build.trail.index.pull.branch, "batch-reads", variant)
        }
    }
}
