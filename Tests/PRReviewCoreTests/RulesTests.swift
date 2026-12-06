import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The fixed rules on the fixture's merged pull request, one suite each: what folds, what rewrites, what reverts, how the
/// head followed its base, how each thread is tracked, how the checks went, the order steps take, and what the texts say.
class FixtureCase: XCTestCase {
    var build: Built.Build!
    var trail: KeptTrail { build.trail }
    func short(_ name: String) -> String { String(build.bench.fixture.sha(name).prefix(7)) }
    func full(_ name: String) -> String { build.bench.fixture.sha(name) }
    func decisions(_ kind: DecisionKind) -> [PRDecision] { trail.decisions.map(\.value).filter { $0.kind == kind } }

    override func setUp() async throws { build = try await Built.shared.build() }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }
}

final class FoldTests: FixtureCase {
    func testA3FoldsIntoB2AndA1IsGoneWithNothingSurviving() {
        let fold = decisions(.rewrite).first { $0.basis == .fold }
        XCTAssertEqual(fold?.step, 16)
        XCTAssertEqual(fold?.outcome.map(\.fact), [.folded])
        XCTAssertEqual(fold?.evidence.map(\.source.ref), [full("a3")])
        let drop = decisions(.drop).first
        XCTAssertEqual(drop?.evidence.map(\.source.ref), [full("a1")])
        XCTAssertEqual(drop?.outcome.map(\.fact), [.gone], "survives 0: no `survives` fact")
        XCTAssertEqual(drop?.hunks.map(\.role), [.removed])
    }
}

final class RewriteTests: FixtureCase {
    func testA3IsAFixupOfA2AndB6RewritesB2ByBlame() {
        let fixup = decisions(.rewrite).first { $0.basis == .fixup }
        XCTAssertEqual(fixup?.evidence.map(\.source.ref), [full("a2"), full("a3")])
        XCTAssertEqual(fixup?.step, 4)
        let blame = decisions(.rewrite).first { $0.basis == .blame }
        XCTAssertEqual(blame?.evidence.map(\.source.ref), [full("b2"), full("b6")])
        XCTAssertEqual(blame?.outcome.first?.lines, 1)
        XCTAssertFalse(decisions(.rewrite).contains { $0.basis == .blame && $0.evidence.first?.source.ref == full("a2") },
                       "fixup wins over blame for the same pair")
    }

    func testTheRangeDiffChangeHasItsInterdiffAndB4IsARevertNotADrop() {
        let ranged = decisions(.rewrite).first { $0.basis == .rangeDiff }
        XCTAssertEqual(ranged?.evidence.map(\.source.ref), [full("a2"), full("b2")])
        XCTAssertEqual(ranged?.hunks.map(\.kind), [.interdiff])
        XCTAssertFalse(decisions(.drop).contains { $0.evidence.contains { $0.source.ref == full("b4") || $0.source.ref == full("b3") } })
        XCTAssertFalse(decisions(.rewrite).contains { $0.evidence.contains { $0.source.ref == full("b4") } })
    }
}

final class RevertTests: FixtureCase {
    func testTheMessageFormRevertsB3AtB4() {
        let revert = decisions(.revert)
        XCTAssertEqual(revert.count, 1)
        XCTAssertEqual(revert[0].basis, .revertMessage)
        XCTAssertEqual(revert[0].step, trail.step(of: "b4")?.id)
        XCTAssertEqual(revert[0].outcome.first?.commit, short("b3"))
        XCTAssertEqual(revert[0].evidence.map(\.source.ref), [full("b3"), full("b4")])
        XCTAssertEqual(revert[0].hunks.map(\.role), [.introduced, .changed])
    }
}

final class SyncTests: FixtureCase {
    func testTheForcePushIsARebaseThatChangedAndMiResolvedAConflict() {
        let rebase = decisions(.sync).first { $0.basis == .rebase }
        XCTAssertEqual(rebase?.step, 16)
        XCTAssertEqual(rebase?.outcome.map(\.fact), [.changed])
        XCTAssertEqual(Set(rebase?.links.map(\.basis) ?? []), [.sameCommit], "linked to the rewrite decisions of its pairs")
        let merge = decisions(.sync).first { $0.basis == .mergeIn }
        XCTAssertEqual(merge?.step, trail.step(of: "mi")?.id)
        XCTAssertEqual(merge?.outcome.map(\.fact), [.conflicts])
        XCTAssertEqual(merge?.hunks.map(\.kind), [.resolution])
        XCTAssertEqual(merge?.hunks.first?.path, "README.md")
    }
}

final class ThreadTrackTests: FixtureCase {
    func testT1IsTouchedAtTheForcePushOutdatedAndResolvedWithNoTime() {
        let t1 = trail.decision(3)
        XCTAssertEqual(t1.outcome.map(\.fact), [.replied, .touched, .approved, .outdated, .resolved])
        XCTAssertEqual(t1.outcome[1].step, 16)
        XCTAssertEqual(t1.hunks.map(\.kind), [.anchored, .change])
        XCTAssertEqual(t1.evidence.map(\.source.ref), ["101", "102"])
        XCTAssertEqual(trail.index.gaps.first { $0.kind == .resolutionTime }?.decisions, [3, 11])
    }

    func testT2IsTouchedByB6AndT3StaysOpen() {
        let t2 = trail.decision(11), t3 = trail.decision(12)
        XCTAssertEqual(t2.outcome.first?.fact, .touched)
        XCTAssertEqual(t2.outcome.first?.step, trail.step(of: "b6")?.id)
        XCTAssertEqual(t2.outcome.first { $0.fact == .resolved }?.by, "dev-three")
        XCTAssertEqual(t3.outcome.map(\.fact), [.open])
        XCTAssertEqual(t3.about?.path, "src/reader.swift")
        XCTAssertEqual(t3.about?.line, 11)
        XCTAssertFalse(trail.index.gaps.contains { $0.kind == .unanchored }, "every signed-in thread meets a final hunk")
    }
}

final class ChecksTests: FixtureCase {
    func testTheRedStretchPassesAtMiQuotingRun9002AndB6IsARerun() {
        let transition = decisions(.checks).first { $0.basis == .transition }
        XCTAssertEqual(transition?.step, trail.step(of: "a3")?.id)
        XCTAssertEqual(transition?.outcome.first?.fact, .passed)
        XCTAssertEqual(transition?.outcome.first?.step, trail.step(of: "mi")?.id)
        XCTAssertEqual(transition?.evidence.map(\.source.kind), [.check, .run])
        let rerun = decisions(.checks).first { $0.basis == .rerun }
        XCTAssertEqual(rerun?.step, trail.step(of: "b6")?.id)
        XCTAssertEqual(rerun?.evidence.count, 2, "the failure, then the success")
        XCTAssertEqual(build.bench.reading.calls.filter { $0.hasPrefix("runs") }, ["runs 9002"], "only the stretch's last red run is read")
    }
}

final class StepOrderTests: FixtureCase {
    func testCommitsAtTheirDatesEventsAtHostTimeParentsFirstAndReplacedCommitsBeforeTheirPush() {
        let steps = trail.steps.map(\.value)
        XCTAssertEqual(steps[0].kind, .opened)
        XCTAssertTrue(steps.dropFirst().allSatisfy { $0.kind != .opened })
        let a = ["a1", "a2", "a3"].compactMap { trail.step(of: $0)?.id }
        XCTAssertEqual(a, [2, 3, 4])
        XCTAssertLessThan(a.last!, 5, "replaced commits come before the force push that replaced them")
        let b = ["b1", "b2", "b3", "b4", "b5"].compactMap { trail.step(of: $0)?.id }
        XCTAssertLessThan(b.last!, 16)
        for step in steps where step.kind == .commit || step.kind == .mergeIn {
            for parent in step.parents ?? [] {
                if let earlier = steps.first(where: { $0.commit == parent }) { XCTAssertLessThan(earlier.id, step.id, "a commit never before its parent") }
            }
        }
        let timed = steps.dropFirst().filter { ![.commit, .mergeIn].contains($0.kind) }
        XCTAssertEqual(timed.map(\.at), timed.map(\.at).sorted(), "events in host time")
        XCTAssertEqual(trail.stepRows[27...28], ["28 merged", "29 closed"], "a tie goes by kind")
    }

    func testMinorKindsAreCountedInTrailAndListedInIteration() {
        let minor: Set<StepKind> = [.request, .label, .link, .reference, .branchDeleted]
        XCTAssertFalse(trail.index.steps.contains { minor.contains($0.kind) })
        XCTAssertEqual(trail.index.trail.counts.minor, 6)
        let listed = trail.iterations.flatMap(\.value.steps).map(\.kind)
        XCTAssertTrue(minor.isSubset(of: Set(listed)))
    }
}

final class MentionsTests: FixtureCase {
    func testPathsSymbolsQuotesAndCommitsAreFoundAndTheReadmeIsUnstated() {
        XCTAssertEqual(trail.file("src/entries.swift")?.said?.map(\.match), [.path])
        let body = trail.step(27)
        XCTAssertEqual(body.kind, .body)
        XCTAssertEqual(Set(body.mentions?.map(\.match) ?? []).isSuperset(of: [.quote, .path]), true, "the body's last revision quotes a line and names a path")
        let review = trail.step(22)
        XCTAssertEqual(review.mentions?.first?.match, .commit)
        XCTAssertEqual(review.mentions?.first?.text, short("b6"))
        let b6 = trail.step(of: "b6")
        XCTAssertEqual(b6?.mentions?.first?.match, .symbol, "b6's message names a symbol its own change holds")
        XCTAssertEqual(b6?.mentions?.first?.text, "entryCount")
        XCTAssertEqual(b6?.mentions?.first?.spread, 1)
        XCTAssertEqual(trail.step(of: "b4")?.mentions?.first?.match, .commit, "a revert names its commit")
        let unstated = trail.index.gaps.first { $0.kind == .unstated }
        XCTAssertEqual(unstated?.paths, ["README.md"])
        XCTAssertFalse(unstated?.looked?.isEmpty ?? true, "it says where it looked")
    }
}

final class EditsTests: FixtureCase {
    func testTheBodysRevisionsAreOneTextDecisionWithTwoDiffsAndTheCommentsEditIsOnItsStep() {
        let body = decisions(.text).first { $0.basis == .body }
        XCTAssertEqual(body?.evidence.map(\.source.kind), [.edit, .edit])
        XCTAssertEqual(body?.outcome.first?.step, 27)
        XCTAssertEqual(trail.step(18).edits?.count, 1, "the issue comment's one edit")
        XCTAssertTrue(build.lines.contains { $0.contains("diff --no-index") }, "made by git over scratch files")
        XCTAssertFalse(build.lines.contains { $0.contains("diff --no-index") && $0.contains("/github/") }, "never in the store")
        let title = decisions(.text).first { $0.basis == .title }
        XCTAssertEqual(title?.step, 17)
    }
}
