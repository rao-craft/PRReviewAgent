import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// A trail is kept whole at its path with the index and its anchors, and every follow-up reads only it: no command, no
/// call to git. A kept trail is found by id, by link, by number, the only one, or with `repository` beside a number.
final class KeepTests: XCTestCase {
    var build: Built.Build!

    override func setUp() async throws { build = try await Built.shared.build("base", url: "harbor/tidebook#7") }

    override func tearDown() { XCTAssertEqual(build?.bench.tripwire.tripped, "", "prreview ran gh or curl") }

    func testTheTrailTheIndexAndTheAnchorsAreKept() throws {
        let store = TrailStore(support: build.bench.support)
        let rows = try store.index().trails.filter { $0.id == build.trail.id }
        let row = try XCTUnwrap(rows.first)
        XCTAssertEqual(row.file, "harbor/tidebook/7/\(build.trail.head).\(build.trail.digest).json")
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.trails + "/" + row.file))
        XCTAssertEqual(row.state, .merged)
        XCTAssertEqual(try store.trail(file: row.file).format, "prreview-trail/1")
        XCTAssertEqual(try store.index().format, "prreview-index/1")
        XCTAssertEqual(build.trail.anchors.comments.keys.sorted(), ["101", "102", "103", "104"])
        XCTAssertEqual(build.trail.anchors.issueComments.keys.sorted(), ["202"])
        XCTAssertEqual(build.trail.anchors.reviews.keys.sorted(), ["301", "302", "303", "304"])
        XCTAssertEqual(build.trail.anchors.commits.count, 10)
        let gits = try FileManager.default.contentsOfDirectory(atPath: store.folder(repository: "harbor/tidebook", number: 7)).filter { $0.hasPrefix("git-") }
        XCTAssertEqual(gits.count, 1, "the git layer is kept by its key")
        XCTAssertEqual(build.trail.id, build.trail.index.trail.id)
        var renamed = build.trail
        renamed.name()
        XCTAssertEqual(renamed.id, build.trail.id, "the id is the head and the digest of what is kept")
    }

    func testFollowUpsRunNoCommandAndCallNothing() async throws {
        let bench = build.bench
        let calls = bench.reading.calls
        bench.log.clear()
        let id = build.trail.id
        let requests = [
            PRReviewRequest(action: .trail, trail: id),
            PRReviewRequest(action: .step, url: Bench.pull, step: 9),
            PRReviewRequest(action: .decision, number: 7, decision: 3),
            PRReviewRequest(action: .file, number: 7, repository: "Harbor/Tidebook", path: "src/reader.swift"),
            PRReviewRequest(action: .iteration, step: nil, iteration: 3),
            PRReviewRequest(action: .decision, trail: id, decision: 17, page: 1),
        ]
        for request in requests {
            let page = try await bench.call(request)
            XCTAssertEqual(page.trail?.id, id, "\(request)")
            XCTAssertEqual(page.action, request.action?.rawValue)
        }
        XCTAssertEqual(bench.log.lines, [], "a follow-up runs nothing")
        XCTAssertEqual(bench.reading.calls, calls, "a follow-up calls no git action")
    }

    func testAKeptReadByIdGivesTheBuildsOwnBytes() async throws {
        let kept = try await build.bench.call(PRReviewRequest(action: .trail, trail: build.trail.id))
        XCTAssertEqual(CanonicalJSON.data(kept), CanonicalJSON.data(build.page))
    }

    func testANumberKeptForTwoRepositoriesNeedsRepository() async throws {
        let support = try FixtureRepo.temporary("two")
        let store = TrailStore(support: support)
        try store.keep(build.trail)
        var other = build.trail
        other.repository = "dock/tidebook"
        other.index.trail.repository = "dock/tidebook"
        other.name()
        try store.keep(other)
        let run = build.bench.run
        do {
            _ = try await run.run(PRReviewRequest(action: .decision, number: 7, decision: 1, support: support))
            XCTFail("answered for two repositories")
        } catch let error as PRReviewError {
            XCTAssertEqual(error.reasons, ["#7 is kept for dock/tidebook, harbor/tidebook: give `repository`, or `url`."])
        }
        let narrowed = try await run.run(PRReviewRequest(action: .decision, number: 7, repository: "dock/tidebook", decision: 1, support: support))
        XCTAssertEqual(narrowed.trail?.id, other.id)
        let linked = try await run.run(PRReviewRequest(action: .decision, url: Bench.pull, decision: 1, support: support))
        XCTAssertEqual(linked.trail?.id, build.trail.id)
        do {
            _ = try await run.run(PRReviewRequest(action: .decision, decision: 1, support: support))
            XCTFail("answered for two trails")
        } catch let error as PRReviewError {
            XCTAssertEqual(error.reasons, ["2 trails are kept: give `trail`, an id an answer gave, or `url`."])
        }
        do {
            _ = try await run.run(PRReviewRequest(action: .decision, url: Bench.pull, trail: other.id, decision: 1, support: support))
            XCTFail("answered a link and a trail of two pull requests")
        } catch let error as PRReviewError {
            XCTAssertEqual(error.kind, .call)
        }
    }

    func testAFilesBaseHistoryIsMadeOnceAndKeptBesideTheTrail() async throws {
        let bench = build.bench
        bench.log.clear()
        let first = try await bench.call(PRReviewRequest(action: .file, url: Bench.pull, path: "src/reader.swift", depth: 2))
        XCTAssertFalse(bench.log.lines.isEmpty, "G12 runs once")
        XCTAssertFalse(first.file?.hunks.first?.history?.isEmpty ?? true)
        bench.log.clear()
        let again = try await bench.call(PRReviewRequest(action: .file, url: Bench.pull, path: "src/reader.swift", depth: 2))
        XCTAssertEqual(bench.log.lines, [], "then it is read from beside the trail")
        XCTAssertEqual(CanonicalJSON.data(first), CanonicalJSON.data(again))
        let file = try TrailStore(support: bench.support).index().trails.first { $0.id == build.trail.id }!.file
        XCTAssertTrue(FileManager.default.fileExists(atPath: TrailStore(support: bench.support).historyPath(trailFile: file, path: "src/reader.swift", depth: 2)))
    }
}
