import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// Every page of every action is at most 8,000 characters of canonical JSON with room for `paths`, and the pages join to
/// the whole: nothing twice, nothing missing; a hunk or a `said` longer than a page is split into numbered parts.
final class PagesTests: XCTestCase {
    var build: Built.Build!

    override func setUp() async throws { build = try await Built.shared.build() }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }

    func fits(_ pages: [PRReviewFacts], _ label: String) {
        for (index, page) in pages.enumerated() {
            XCTAssertLessThanOrEqual(CanonicalJSON.size(page) + 11, Pages.budget, "\(label) page \(index + 1)")
            if pages.count > 1 {
                XCTAssertEqual(page.more, PRMore(page: index + 1, of: pages.count), label)
            } else {
                XCTAssertNil(page.more, label)
            }
        }
    }

    func testEveryPageOfEveryActionFitsFocusIncluded() throws {
        let trail: KeptTrail = build.trail
        let focus = FocusResolve.resolve(try PullLink.parse(Bench.pull + "/files#discussion_r101"), in: trail)
        fits(Pages.trail(trail, focus: focus), "trail")
        for unit in trail.steps { fits(Pages.step(unit, trail: trail.index.trail), "step \(unit.value.id)") }
        for unit in trail.decisions { fits(Pages.decision(unit, trail: trail.index.trail), "decision \(unit.value.id)") }
        for unit in trail.files { fits(Pages.file(unit, trail: trail.index.trail), "file \(unit.value.path)") }
        for unit in trail.iterations { fits(Pages.iteration(unit, trail: trail.index.trail), "iteration \(unit.value.n)") }
    }

    func testTheFixturesTrailIsOnePageAndTheUnitsJoinToTheWhole() throws {
        let trail: KeptTrail = build.trail
        let pages = Pages.trail(trail, focus: nil)
        XCTAssertEqual(pages.count, 1)
        XCTAssertEqual(pages[0].decisions, trail.index.decisions)
        XCTAssertEqual(pages[0].steps, trail.index.steps)
        XCTAssertEqual(pages[0].files, trail.index.files)
        XCTAssertEqual(pages[0].gaps, trail.index.gaps)
        for unit in trail.decisions {
            let joined = Pages.decision(unit, trail: trail.index.trail).flatMap { $0.decision?.evidence ?? [] }
            let quotes: [String] = unit.value.evidence.map { $0.quote }
            XCTAssertEqual(Self.whole(joined), quotes, "decision \(unit.value.id)")
        }
    }

    func testAFiftyFileTrailFitsPageOneAndAFourHundredFileTrailPages() throws {
        let fifty = SyntheticTrail.shaped(build.trail, files: 50, steps: 24, decisions: 12)
        let one = Pages.trail(fifty, focus: nil)
        XCTAssertEqual(one.count, 1)
        XCTAssertEqual(one[0].files?.count, 50)
        fits(one, "50 files")

        let many = SyntheticTrail.shaped(build.trail, files: 400, steps: 24, decisions: 17)
        let pages = Pages.trail(many, focus: nil)
        XCTAssertGreaterThan(pages.count, 1)
        fits(pages, "400 files")
        XCTAssertEqual(pages.flatMap { $0.files ?? [] }, many.index.files, "nothing twice, nothing missing")
        XCTAssertEqual(pages.flatMap { $0.decisions ?? [] }, many.index.decisions)
        XCTAssertEqual(pages.flatMap { $0.steps ?? [] }, many.index.steps)
        XCTAssertTrue(pages.allSatisfy { $0.pull == many.index.pull && $0.iterations == many.index.iterations })
    }

    func testAHunkAndASaidLongerThanAPageAreSplitIntoParts() throws {
        let trail: KeptTrail = build.trail
        var decision = trail.decisions[0]
        let text = "@@ -1,0 +1,300 @@\n" + SyntheticTrail.lines(300)
        decision.value.hunks = [PRHunk(id: 99, kind: .change, path: "src/reader.swift", text: text)]
        let pages = Pages.decision(decision, trail: trail.index.trail)
        XCTAssertGreaterThan(pages.count, 2)
        fits(pages, "long hunk")
        let parts: [PRHunk] = pages.flatMap { $0.decision?.hunks ?? [] }
        let numbers: [Int] = parts.compactMap { $0.part }
        XCTAssertEqual(numbers, Array(1...parts.count))
        XCTAssertTrue(parts.allSatisfy { $0.of == parts.count && $0.id == 99 })
        let texts: [String] = parts.map { $0.text }
        XCTAssertEqual(texts.joined(separator: "\n"), text)

        var step = trail.steps[17]
        let said = SyntheticTrail.lines(250)
        step.value.said = said
        let saidPages = Pages.step(step, trail: trail.index.trail)
        XCTAssertGreaterThan(saidPages.count, 1)
        fits(saidPages, "long said")
        let saids: [String] = saidPages.compactMap { $0.step?.said }
        XCTAssertEqual(saids.joined(separator: "\n"), said)
        let first: PRPart? = saidPages.first?.step?.saidPart
        XCTAssertEqual(first, PRPart(part: 1, of: saidPages.count))
    }

    /// Quotes with their parts joined back.
    static func whole(_ evidence: [PREvidence]) -> [String] {
        var out: [String] = []
        for item in evidence {
            if let part = item.part, part > 1 { out[out.count - 1] += "\n" + item.quote } else { out.append(item.quote) }
        }
        return out
    }
}
