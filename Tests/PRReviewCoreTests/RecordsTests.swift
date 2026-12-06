import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// git's `history` answer is held to its manifest rules before anything is read: every record inside `support/github`,
/// every listed record present and JSON, and the format `git-history/1`. A break is a fault, said as it is.
final class RecordsTests: XCTestCase {
    var benches: [Bench] = []

    override func tearDown() {
        for bench in benches { XCTAssertEqual(bench.tripwire.tripped, "", "prreview ran gh or curl") }
    }

    /// git's `history` played from `base`, then changed by `change` before prreview reads it.
    struct Tampered: RepositoryReading {
        let inner: StandInReading
        let change: @Sendable (inout GitHistoryView, String) throws -> Void
        func status() async throws -> GitStatusView { try await inner.status() }
        func openPulls(owner: String, name: String, branch: String) async throws -> GitPullsView { try await inner.openPulls(owner: owner, name: name, branch: branch) }
        func run(owner: String, name: String, id: Int) async throws -> GitRunView { try await inner.run(owner: owner, name: name, id: id) }
        func history(_ ask: HistoryAsk) async throws -> GitHistoryView {
            var view = try await inner.history(ask)
            try change(&view, ask.into + "/harbor/tidebook/pull/7/records")
            return view
        }
    }

    func fault(_ variant: String = "base", change: (@Sendable (inout GitHistoryView, String) throws -> Void)? = nil) async throws -> String {
        let bench = try Bench(variant: variant)
        benches.append(bench)
        var run = bench.run
        if let change { run.reading = Tampered(inner: bench.reading, change: change) }
        do {
            _ = try await run.run(PRReviewRequest(url: Bench.pull, directory: FixtureRepo.shared.work, support: bench.support))
            XCTFail("answered")
            return ""
        } catch let fault as PRReviewFault {
            return fault.description
        }
    }

    func testARecordOutsideSupportGithubIsAFault() async throws {
        let said = try await fault("bad-path")
        XCTAssertTrue(said.hasPrefix("git's `history` lists the record `pull` at "), said)
        XCTAssertTrue(said.contains("/elsewhere/pull.json, outside "), said)
    }

    func testAListedRecordMissingOrNotJSONIsAFault() async throws {
        var said = try await fault { _, records in try FileManager.default.removeItem(atPath: records + "/reviews.json") }
        XCTAssertTrue(said.hasPrefix("git's `history` lists the record `reviews` at "), said)
        XCTAssertTrue(said.hasSuffix("and there is no such file."), said)
        said = try await fault { _, records in try Data("{not json".utf8).write(to: URL(fileURLWithPath: records + "/checks.json")) }
        XCTAssertTrue(said.hasSuffix("checks.json, and it is not JSON."), said)
    }

    func testAnotherFormatOrPullRequestIsAFault() async throws {
        var said = try await fault { view, _ in view.history?.format = "git-history/2" }
        XCTAssertEqual(said, "git's `history` answered format git-history/2, and prreview reads `git-history/1`.")
        said = try await fault { view, _ in view.history?.number = 8 }
        XCTAssertEqual(said, "git's `history` answered for #8, and the call named #7.")
        said = try await fault { view, _ in view.repository = "dock/tidebook" }
        XCTAssertEqual(said, "git's `history` answered for dock/tidebook, and the call named harbor/tidebook.")
        said = try await fault { view, _ in view.history?.access = nil }
        XCTAssertTrue(said.contains("no `history.access`"), said)
    }

    func testEachRecordReaderReadsItsFile() throws {
        let records = FakeHistory.folder + "/base/records/"
        func data(_ name: String) throws -> Data {
            Data(FixtureRepo.shared.substitute(try String(contentsOfFile: records + name + ".json", encoding: .utf8), into: "/x", support: "/x").utf8)
        }
        let pull = try JSONDecoder().decode(PullRecord.self, from: data("pull"))
        XCTAssertEqual(pull.head?.sha, FixtureRepo.shared.sha("b6"))
        XCTAssertEqual(try JSONDecoder().decode(TimelineRecord.self, from: data("timeline")).items.count, 24)
        XCTAssertEqual(try JSONDecoder().decode(ReviewsRecord.self, from: data("reviews")).items.count, 4)
        XCTAssertEqual(try JSONDecoder().decode(ReviewCommentsRecord.self, from: data("review-comments")).items.count, 4)
        XCTAssertEqual(try JSONDecoder().decode(IssueCommentsRecord.self, from: data("issue-comments")).items.count, 1)
        _ = try JSONDecoder().decode(HeaderRecord.self, from: data("header"))
        _ = try JSONDecoder().decode(ThreadsRecord.self, from: data("threads"))
        _ = try JSONDecoder().decode(EditsRecord.self, from: data("edits"))
        _ = try JSONDecoder().decode(ChecksRecord.self, from: data("checks"))
        _ = try JSONDecoder().decode(CommitsRecord.self, from: data("commits"))
        _ = try JSONDecoder().decode(FilesRecord.self, from: data("files"))
        _ = try JSONDecoder().decode(UnservedCommitsRecord.self, from: data("unserved-commits"))
        let rest = Data(FixtureRepo.shared.substitute(try String(contentsOfFile: FakeHistory.folder + "/anonymous/records/timeline-rest.json", encoding: .utf8), into: "/x", support: "/x").utf8)
        XCTAssertFalse(try JSONDecoder().decode(TimelineRestRecord.self, from: rest).items.isEmpty)
    }
}
