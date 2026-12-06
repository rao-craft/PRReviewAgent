import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The fixture's merged pull request, read by link through the stand-in `history`, exactly: its iterations, steps,
/// decisions, files and gaps.
final class TrailBuildTests: XCTestCase {
    var build: Built.Build!

    override func setUp() async throws { build = try await Built.shared.build() }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }

    func testIterationsAreTheUnservedFirstHeadThenTheTwoServedOnes() throws {
        let rows = build.trail.index.iterations
        XCTAssertEqual(rows.map(\.n), [1, 2, 3])
        XCTAssertEqual(rows[0].head, "1111111")
        XCTAssertFalse(rows[0].served)
        XCTAssertEqual(rows[0].commits, 0)
        XCTAssertEqual(rows[1].head, String(build.bench.fixture.sha("a3").prefix(7)))
        XCTAssertEqual(rows[1].commits, 3)
        XCTAssertTrue(rows[1].served)
        XCTAssertEqual(rows[1].rewrite, PRRewriteCounts(step: 5))
        XCTAssertEqual(rows[2].head, String(build.bench.fixture.sha("b6").prefix(7)))
        XCTAssertEqual(rows[2].commits, 7)
        XCTAssertEqual(rows[2].rewrite, PRRewriteCounts(step: 16, same: 0, changed: 1, dropped: 2, added: 4))
        XCTAssertEqual(rows.map(\.first), [1, 2, 11])
        XCTAssertEqual(rows.map(\.last), [1, 10, 30])
    }

    func testStepsAreInTheirOrderWithOpenedFirst() throws {
        XCTAssertEqual(build.trail.stepRows, [
            "1 opened", "2 commit", "3 commit", "4 commit", "5 force-push", "6 request", "7 ready", "8 label", "9 review", "10 review",
            "11 commit", "12 commit", "13 commit", "14 commit", "15 commit", "16 force-push", "17 title", "18 comment", "19 request",
            "20 review", "21 merge-in", "22 review", "23 commit", "24 link", "25 reference", "26 body", "27 body", "28 merged",
            "29 closed", "30 branch-deleted",
        ])
        let commits = ["a1", "a2", "a3", "b1", "b2", "b3", "b4", "b5", "mi", "b6"].map { build.trail.step(of: $0)?.id }
        XCTAssertEqual(commits, [2, 3, 4, 11, 12, 13, 14, 15, 21, 23])
        XCTAssertEqual(build.trail.index.trail.counts.steps, 30)
        XCTAssertEqual(build.trail.index.trail.counts.minor, 6)
        XCTAssertEqual(build.trail.index.steps.count, 24, "minor kinds are counted in `trail`, listed in `iteration`")
        XCTAssertEqual(build.trail.iterations[2].value.steps.count, 20)
    }

    func testEveryDecisionWithItsKindBasisAndOutcome() throws {
        XCTAssertEqual(build.trail.decisionRows, [
            "rewrite fixup: rewritten",
            "checks transition: passed",
            "thread thread: replied touched approved outdated resolved",
            "request changes-requested: pushed approved",
            "revert revert-message: reverted",
            "rewrite range-diff: rewritten",
            "rewrite fold: folded",
            "drop range-diff: gone",
            "sync rebase: changed",
            "text title: changed",
            "thread thread: touched outdated resolved",
            "thread thread: open",
            "sync merge-in: conflicts",
            "rewrite blame: rewritten",
            "checks rerun: rerun",
            "text body: changed",
            "end merged: squashed approved-before-head open",
        ])
    }

    func testFilesAreTheFinalDiffInBytewiseOrder() throws {
        XCTAssertEqual(build.trail.index.files, ["README.md", "src/entries.swift", "src/reader.swift"])
        XCTAssertEqual(build.trail.index.pull.size, PRSize(commits: 7, files: 3, additions: 28, deletions: 3))
        let entries = try XCTUnwrap(build.trail.file("src/entries.swift"))
        XCTAssertEqual(entries.steps, [3, 4, 12, 13, 14, 23])
        XCTAssertEqual(entries.hunks.first?.shapedBy, [12, 23])
        XCTAssertEqual(entries.hunks.first?.decisions, [11])
        let reader = try XCTUnwrap(build.trail.file("src/reader.swift"))
        XCTAssertEqual(reader.hunks.first?.shapedBy, [11])
        XCTAssertEqual(reader.hunks.first?.decisions, [3, 12], "T1 carried through the force push, and T3, land in the final hunk")
        XCTAssertEqual(Set(reader.hunks.first?.base.map(\.commit) ?? []).count, 2, "the base writers: m1 and m2")
    }

    func testGapsAreTheUnservedAndLostHeadTheResolutionTimesAndTheUnstatedReadme() throws {
        let gaps = build.trail.index.gaps
        XCTAssertEqual(gaps.map(\.kind), [.unserved, .lost, .resolutionTime, .unstated])
        XCTAssertEqual(gaps[0].said, "fatal: remote error: upload-pack: not our ref " + String(repeating: "1", count: 40))
        XCTAssertEqual(gaps[0].steps, [5])
        XCTAssertEqual(gaps[1].steps, [5])
        XCTAssertEqual(gaps[2].decisions, [3, 11])
        XCTAssertEqual(gaps[3].paths, ["README.md"])
    }

    func testThePullRequestRowSaysHowItEndedAndAsWhomGitHubWasRead() throws {
        let pull = build.trail.index.pull
        XCTAssertEqual(pull.state, .merged)
        XCTAssertEqual(pull.ended?.how, .squashed)
        XCTAssertEqual(pull.ended?.by, "dev-two")
        XCTAssertEqual(pull.ended?.commit, String(build.bench.fixture.sha("s1").prefix(7)))
        XCTAssertEqual(pull.read, PRRead(readAs: .gh, user: "dev-one", visibility: .public))
        XCTAssertEqual(pull.viewer, PRViewer(login: "dev-one", roles: [.author, .commenter]))
        XCTAssertEqual(pull.closes.map(\.number), [5, 9])
        XCTAssertEqual(pull.closes.map(\.basis), [.keyword, .linked])
        XCTAssertEqual(pull.branch, "batch-reads", "the head branch is deleted; its name is still the pull request's")
        XCTAssertEqual(build.trail.id, build.trail.index.trail.id)
        XCTAssertTrue(build.trail.id.hasPrefix("harbor/tidebook#7@" + String(build.bench.fixture.sha("b6").prefix(7)) + "."))
    }

    func testThreadsAreCarriedForwardResolvedOrOpen() throws {
        let t1 = build.trail.decision(3), t2 = build.trail.decision(11), t3 = build.trail.decision(12)
        XCTAssertEqual(t1.about?.path, "src/reader.swift")
        XCTAssertEqual(t1.about?.line, 14)
        XCTAssertEqual(t1.outcome.first { $0.fact == .touched }?.step, 16, "touched at the force push")
        XCTAssertEqual(t1.outcome.first { $0.fact == .resolved }?.by, "dev-two")
        XCTAssertEqual(t2.outcome.first { $0.fact == .touched }?.step, 23, "touched by b6")
        XCTAssertEqual(t3.outcome.map(\.fact), [.open])
        XCTAssertEqual(build.trail.step(16).follows, [3])
        XCTAssertEqual(build.trail.step(23).follows, [11])
        XCTAssertTrue(t1.links.contains(PRLink(decision: 4, basis: .sameThread)))
    }

    func testRewritesDropsAndTheRevertAreFoundByTheirRules() throws {
        let fixup = build.trail.decision(1)
        XCTAssertEqual(fixup.outcome.first?.lines, 2)
        XCTAssertEqual(fixup.hunks.map(\.role), [.introduced, .changed])
        let blame = build.trail.decision(14)
        XCTAssertEqual(blame.step, 23)
        XCTAssertEqual(blame.evidence.map(\.source.ref), [build.bench.fixture.sha("b2"), build.bench.fixture.sha("b6")])
        let revert = build.trail.decision(5)
        XCTAssertEqual(revert.outcome.first?.commit, String(build.bench.fixture.sha("b3").prefix(7)))
        XCTAssertFalse(build.trail.decisions.contains { $0.value.kind == .drop && $0.value.basis == .blame }, "b4 is a revert, not a drop")
        let pairs = build.trail.iterations[2].value.rewrite?.pairs ?? []
        XCTAssertEqual(pairs.map(\.mark), [.dropped, .added, .changed, .dropped, .added, .added, .added], "git's order: a1 <, b1 >, a2 ! b2, a3 <, b3–b5 >")
        XCTAssertEqual(pairs.compactMap(\.decision), [8, 6, 7])
    }

    func testChecksSyncsTextsAndTheEnd() throws {
        let transition = build.trail.decision(2)
        XCTAssertEqual(transition.outcome.first?.step, 21, "passed at mi")
        XCTAssertTrue(transition.evidence.contains { $0.source.kind == .run && $0.source.ref == "9002" && $0.quote.contains("Run tests") })
        XCTAssertEqual(build.trail.step(of: "a3")?.checks?.first?.state, .failure)
        XCTAssertEqual(build.trail.index.steps.first { $0.id == 23 }?.checks, .success)
        XCTAssertEqual(build.trail.decision(13).hunks.map(\.kind), [.resolution])
        XCTAssertEqual(build.trail.decision(16).evidence.count, 2, "the body's two later revisions, as diffs")
        XCTAssertEqual(build.trail.decision(17).outcome.last?.lines, 1, "one thread still open")
        XCTAssertEqual(build.reading_calls, ["history", "runs 9002"])
    }
}

extension Built.Build {
    /// What the build asked of git, in order.
    var reading_calls: [String] { bench.reading.calls }
}
