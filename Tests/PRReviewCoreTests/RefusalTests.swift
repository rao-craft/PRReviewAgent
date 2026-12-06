import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// Every refusal of §14: the three sign-in reasons git's `history` answers for a private repository, each with its reason
/// word and the same call again; GitAgent's own refusals kept kind for kind and word for word; the links, fields and units
/// a caller corrects; and a git read that never answers, ended at its limit.
final class RefusalTests: XCTestCase {
    var benches: [Bench] = []

    override func tearDown() {
        for bench in benches { XCTAssertEqual(bench.tripwire.tripped, "", "prreview ran gh or curl") }
    }

    func bench(_ variant: String = "base") throws -> Bench {
        let bench = try Bench(variant: variant)
        benches.append(bench)
        return bench
    }

    func refusal(_ bench: Bench, _ request: PRReviewRequest, file: StaticString = #filePath, line: UInt = #line) async -> PRReviewError? {
        do {
            _ = try await bench.call(request)
            XCTFail("the call answered", file: file, line: line)
            return nil
        } catch let error as PRReviewError {
            return error
        } catch {
            XCTFail("not a refusal: \(error)", file: file, line: line)
            return nil
        }
    }

    // MARK: Sign-in, through git's `history`

    func testSignedOutSaysThePageAndCodeGitStartedAndTheSameCallAgain() async throws {
        let bench = try bench("signed-out")
        let error = await refusal(bench, PRReviewRequest(url: Bench.pull))
        XCTAssertEqual(error?.kind, .reach)
        let reason = try XCTUnwrap(error?.reasons.first)
        XCTAssertTrue(reason.hasPrefix("`git` needs a sign-in to read harbor/tidebook#7 (`signed-out`):"), reason)
        XCTAssertTrue(reason.contains("opens https://github.com/login/device and enters WDJB-MJHT"), reason)
        XCTAssertTrue(reason.hasSuffix("call prreview again with {\"url\":\"https://github.com/harbor/tidebook/pull/7\"}."), reason)
        XCTAssertEqual(bench.reading.calls, ["history"])
        XCTAssertEqual(bench.log.lines.filter { !$0.hasSuffix(" version") }, [], "nothing past `git version` runs before the sign-in")
    }

    func testPrivateOrMissingNamesEveryReaderThatGot404AndAsksForAToken() async throws {
        let bench = try bench("private-signed-in")
        let error = await refusal(bench, PRReviewRequest(action: .trail, url: Bench.pull + "/files"))
        XCTAssertEqual(error?.kind, .reach)
        let reason = try XCTUnwrap(error?.reasons.first)
        XCTAssertTrue(reason.hasPrefix("`git` cannot see harbor/tidebook#7 (`private-or-missing`): GitHub answered 404 to gh as dev-one, anonymously,"), reason)
        XCTAssertTrue(reason.contains("git asks the person for GH_TOKEN"), reason)
        XCTAssertTrue(reason.contains("never in the conversation"), reason)
        XCTAssertTrue(reason.hasSuffix("with {\"action\":\"trail\",\"url\":\"https://github.com/harbor/tidebook/pull/7/files\"}."), reason)
    }

    func testTokenRefusedAsksForANewToken() async throws {
        let bench = try bench("token-refused")
        let error = await refusal(bench, PRReviewRequest(number: 7, repository: "harbor/tidebook"))
        XCTAssertEqual(error?.kind, .reach)
        let reason = try XCTUnwrap(error?.reasons.first)
        XCTAssertTrue(reason.hasPrefix("`git` cannot read harbor/tidebook#7 (`token-refused`): GitHub refused the GH_TOKEN kept for git (401)"), reason)
        XCTAssertTrue(reason.hasSuffix("with {\"number\":7,\"repository\":\"harbor/tidebook\"}."), reason)
    }

    func testOnceThePersonHasSignedInTheSameCallBuilds() async throws {
        let bench = try bench("signed-out")
        let request = PRReviewRequest(url: Bench.pull)
        _ = await refusal(bench, request)
        bench.reading.variant = "base"
        let page = try await bench.call(request)
        XCTAssertEqual(page.pull?.state, .merged)
        XCTAssertEqual(page.pull?.read.user, "dev-one")
        XCTAssertEqual(bench.reading.calls, ["history", "history", "runs 9002"])
    }

    // MARK: GitAgent's own refusals

    func testEveryRecordedHistoryRefusalKeepsGitAgentsKindAndWords() async throws {
        let rows: [(String, PRReviewError.Kind)] = [("saml", .reach), ("rate-limit", .reach), ("unreachable", .reach), ("no-pull", .call)]
        for (variant, kind) in rows {
            let bench = try bench(variant)
            let recorded = try JSONDecoder().decode([String: AnyCodableText].self,
                                                    from: Data(contentsOf: URL(fileURLWithPath: FakeHistory.folder + "/\(variant).refusal.json")))
            let error = await refusal(bench, PRReviewRequest(url: Bench.pull))
            XCTAssertEqual(error?.kind, kind, variant)
            XCTAssertEqual(error?.reasons, ["`git` refused `history` (\(kind.rawValue)): " + (recorded["reasons"]?.lines.joined(separator: " ") ?? "")], variant)
        }
    }

    func testAnUnreadRunIsAGapNotARefusal() async throws {
        let bench = try bench()
        bench.reading.runs = [9002: "run-unread.refusal"]
        let page = try await bench.call(PRReviewRequest(url: Bench.pull))
        let gap = try XCTUnwrap(page.gaps?.first { $0.kind == .runUnread })
        XCTAssertEqual(gap.decisions, [2])
        XCTAssertTrue(gap.said?.contains("reach") == true && gap.said?.contains("Could not resolve host") == true, gap.said ?? "")
    }

    // MARK: Which pull request

    func testTheFolderGivesTheRepositoryAndItsBranchsOnePullRequest() async throws {
        let bench = try bench()
        bench.reading.status = "status-not-a-repository.refusal"
        var error = await refusal(bench, PRReviewRequest())
        XCTAssertEqual(error?.kind, .call)
        XCTAssertEqual(error?.reasons.first?.hasPrefix("Which repository?"), true)
        XCTAssertEqual(error?.reasons.first?.contains("The folder is not a git repository"), true)

        bench.reading.status = "status-gitlab"
        error = await refusal(bench, PRReviewRequest())
        XCTAssertEqual(error?.reasons, ["The folder's repository is on GitLab, and prreview reads GitHub pull requests only. Name a GitHub pull request with `url`."])

        bench.reading.status = "status"
        bench.reading.pulls = "pulls-none"
        error = await refusal(bench, PRReviewRequest())
        XCTAssertEqual(error?.reasons, ["Which pull request? `url` and `number` are left out, and batch-reads has no open pull request in harbor/tidebook. Give `url` or `number`."])

        bench.reading.pulls = "pulls-two"
        error = await refusal(bench, PRReviewRequest())
        XCTAssertEqual(error?.kind, .call)
        XCTAssertEqual(error?.reasons.first?.contains("has 2 open pull requests in harbor/tidebook: #7"), true)
        XCTAssertEqual(error?.reasons.first?.hasSuffix("Give `number`."), true)
        XCTAssertEqual(bench.reading.calls.filter { $0 == "history" }, [], "no history is read until one pull request is named")
    }

    // MARK: Links and fields

    func testLinksAndFieldsTheCallerCorrects() async throws {
        let bench = try bench()
        var error = await refusal(bench, PRReviewRequest(url: "https://gitlab.com/harbor/tidebook/-/merge_requests/7"))
        XCTAssertEqual(error?.reasons, ["`url` names gitlab.com: prreview reads pull requests on github.com only, for now."])
        error = await refusal(bench, PRReviewRequest(url: "https://github.com/harbor/tidebook/issues/7"))
        XCTAssertEqual(error?.kind, .input)
        error = await refusal(bench, PRReviewRequest(url: Bench.pull, number: 8))
        XCTAssertEqual(error?.reasons, ["`url` names harbor/tidebook#7, and `number` names #8: give one."])
        error = await refusal(bench, PRReviewRequest(url: Bench.pull, repository: "harbor/other"))
        XCTAssertEqual(error?.reasons, ["`url` names harbor/tidebook#7, and `repository` names harbor/other: give one."])
        error = await refusal(bench, PRReviewRequest(number: 7, repository: "tidebook"))
        XCTAssertEqual(error?.reasons, ["`repository` reads tidebook: give it as `owner/name`."])
        XCTAssertEqual(bench.reading.calls, [], "nothing is asked of git for a call the caller corrects")
    }

    func testNothingKeptAndUnknownUnits() async throws {
        let bench = try bench()
        var error = await refusal(bench, PRReviewRequest(action: .step, url: Bench.pull, step: 1))
        XCTAssertEqual(error?.kind, .call)
        error = await refusal(bench, PRReviewRequest(action: .decision, trail: "harbor/tidebook#7@0000000.000000", decision: 1))
        XCTAssertEqual(error?.reasons, ["No trail `harbor/tidebook#7@0000000.000000` is kept: call `trail` with `url` or `number` to read the pull request."])

        let built = try await Built.shared.build()
        let kept = built.bench
        error = await refusal(kept, PRReviewRequest(action: .step, url: Bench.pull, step: 99))
        XCTAssertEqual(error?.reasons, ["The trail has steps 1–30, and the call asked for 99."])
        error = await refusal(kept, PRReviewRequest(action: .decision, url: Bench.pull, decision: 0))
        XCTAssertEqual(error?.reasons, ["The trail has decisions 1–17, and the call asked for 0."])
        error = await refusal(kept, PRReviewRequest(action: .iteration, url: Bench.pull, iteration: 4))
        XCTAssertEqual(error?.reasons, ["The trail has iterations 1–3, and the call asked for 4."])
        error = await refusal(kept, PRReviewRequest(action: .file, url: Bench.pull, path: "nope.swift"))
        XCTAssertEqual(error?.reasons, ["The trail's files are README.md, src/entries.swift, src/reader.swift; `path` reads nope.swift."])
        error = await refusal(kept, PRReviewRequest(action: .file, url: Bench.pull, path: "README.md", depth: 0))
        XCTAssertEqual(error?.reasons, ["`depth` reads 0: give 1 or more."])
        error = await refusal(kept, PRReviewRequest(action: .trail, trail: built.trail.id, page: 9))
        XCTAssertEqual(error?.reasons.first?.hasPrefix("This answer has 1 pages, and the call asked for page 9."), true)
        error = await refusal(kept, PRReviewRequest(action: .decision, url: "https://github.com/harbor/tidebook/pull/8", decision: 1))
        XCTAssertEqual(error?.reasons, ["No trail of #8 in harbor/tidebook is kept: call `trail` with `url` (or `number` 8) first."])
        XCTAssertEqual(kept.tripwire.tripped, "")
    }

    func testNoSupportFolderIsTheHosts() async throws {
        let bench = try bench()
        do {
            _ = try await bench.run.run(PRReviewRequest(url: Bench.pull))
            XCTFail("answered with no support folder")
        } catch let error as PRReviewError {
            XCTAssertEqual(error.kind, .host)
        }
    }

    // MARK: A read that never answers

    func testAGitReadThatHangsIsEndedAtItsLimitNamingTheStep() async throws {
        let bench = try bench()
        let bin = try FixtureRepo.temporary("hang") + "/bin"
        try FileManager.default.createDirectory(atPath: bin, withIntermediateDirectories: true)
        let git = bin + "/git"
        try "#!/bin/sh\ncase \"$*\" in *range-diff*) sleep 30;; esac\nexec /usr/bin/git \"$@\"\n".write(toFile: git, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: git)
        bench.before = [bin]
        bench.limits = PRReviewLimits(git: 1)
        let started = Date()
        let error = await refusal(bench, PRReviewRequest(url: Bench.pull))
        XCTAssertLessThan(Date().timeIntervalSince(started), 25)
        XCTAssertEqual(error?.kind, .reach)
        let reason = try XCTUnwrap(error?.reasons.first)
        XCTAssertTrue(reason.hasPrefix("`git range-diff --no-color --creation-factor=60` ("), reason)
        XCTAssertTrue(reason.contains("did not answer in 1 seconds and was ended"), reason)
        XCTAssertTrue(reason.contains(bench.store), reason)
    }
}

/// A JSON value read only for its strings.
struct AnyCodableText: Decodable {
    var lines: [String]
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let list = try? container.decode([String].self) { lines = list } else if let text = try? container.decode(String.self) { lines = [text] } else { lines = [] }
    }
}
