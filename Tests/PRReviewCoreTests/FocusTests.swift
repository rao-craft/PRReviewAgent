import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// A link's tail or fragment lands on the units of the trail it names, resolved through the kept anchors, so a kept read
/// resolves it the same with no command run.
final class FocusTests: XCTestCase {
    var build: Built.Build!

    override func setUp() async throws { build = try await Built.shared.build() }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }

    func focus(_ rest: String) throws -> PRFocus? {
        FocusResolve.resolve(try PullLink.parse(Bench.pull + FixtureRepo.shared.substitute(rest, into: "", support: "")), in: build.trail)
    }

    func testAReviewCommentLandsOnItsThreadItsReviewStepAndItsHunk() throws {
        let focus = try XCTUnwrap(try self.focus("#discussion_r101"))
        XCTAssertEqual(focus.names, .reviewComment)
        XCTAssertTrue(focus.found)
        XCTAssertEqual(focus.decision, 3)
        XCTAssertEqual(focus.step, 9)
        XCTAssertEqual(focus.path, "src/reader.swift")
        XCTAssertEqual(focus.line, 14)
        XCTAssertEqual(focus.side, .new)
        XCTAssertNotNil(focus.hunk)
        XCTAssertTrue(build.trail.decision(3).hunks.contains { $0.id == focus.hunk && $0.kind == .anchored })
        XCTAssertEqual(try self.focus("#discussion_r102")?.decision, 3, "a reply lands on its root's thread")
    }

    func testAnIssueCommentAndAReviewLandOnTheirSteps() throws {
        let comment = try XCTUnwrap(try focus("#issuecomment-202"))
        XCTAssertEqual(comment.names, .issueComment)
        XCTAssertEqual(comment.step, 18)
        let review = try XCTUnwrap(try focus("#pullrequestreview-303"))
        XCTAssertEqual(review.names, .review)
        XCTAssertEqual(review.step, 20)
        XCTAssertNil(review.decision)
        XCTAssertEqual(try focus("#pullrequestreview-301")?.decision, 4, "the review that asked for changes opened the request")
    }

    func testAFileLineLandsOnTheFinalHunkHoldingIt() throws {
        let hash = Digest.sha256("src/reader.swift")
        let focus = try XCTUnwrap(try self.focus("/files#diff-\(hash)R14"))
        XCTAssertEqual(focus.names, .fileLine)
        XCTAssertTrue(focus.found)
        XCTAssertEqual(focus.path, "src/reader.swift")
        XCTAssertEqual(focus.line, 14)
        XCTAssertEqual(focus.hunk, build.trail.file("src/reader.swift")?.hunks.first?.hunk.id)
        let older = try XCTUnwrap(try self.focus("/files#diff-\(Digest.md5("src/reader.swift"))"))
        XCTAssertEqual(older.path, "src/reader.swift", "an older link's md5 names the same file")
        let outside = try XCTUnwrap(try self.focus("/files#diff-\(hash)R400"))
        XCTAssertFalse(outside.found)
        XCTAssertEqual(outside.path, "src/reader.swift")
        XCTAssertNil(outside.hunk)
    }

    func testACommitTailLandsOnItsStepInItsIteration() throws {
        let focus = try XCTUnwrap(try self.focus("/commits/@a1@"))
        XCTAssertEqual(focus.names, .commit)
        XCTAssertEqual(focus.step, 2)
        XCTAssertEqual(focus.iteration, 2)
        XCTAssertEqual(try self.focus("/files/@b2:7@..@b6:7@")?.step, 23, "the second sha of a range")
        XCTAssertEqual(try self.focus("/commits/@m1:7@")?.found, false, "a base commit is not the pull request's")
    }

    func testTailsWithNothingMoreAndUnknownFragments() throws {
        XCTAssertEqual(try focus("/files")?.names, .files)
        XCTAssertEqual(try focus("/checks")?.found, true)
        XCTAssertEqual(try focus("?tab=1")?.names, .pull)
        XCTAssertEqual(try focus("#top")?.found, false)
        XCTAssertEqual(try focus("#top")?.names, .other)
        XCTAssertEqual(try focus("#discussion_r999")?.found, false, "a comment deleted since")
        XCTAssertNil(try focus(""), "a bare link carries no focus")
    }

    func testABuildByAFragmentLinkAndAKeptReadGiveTheSameFocusAndTheKeptReadRunsNothing() async throws {
        let url = Bench.pull + "#discussion_r101"
        let linked = try await Built.shared.build("base", url: url)
        let bench = linked.bench
        bench.log.clear()
        let calls = bench.reading.calls
        let kept = try await bench.call(PRReviewRequest(url: url, trail: linked.trail.id))
        XCTAssertEqual(linked.page.focus, kept.focus)
        XCTAssertEqual(kept.focus?.decision, 3)
        XCTAssertEqual(bench.log.lines, [])
        XCTAssertEqual(bench.reading.calls, calls)
        XCTAssertEqual(bench.tripwire.tripped, "")
    }
}
