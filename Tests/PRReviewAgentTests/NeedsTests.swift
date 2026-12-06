import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// What prreview asks of git, and in what order: a link names the repository, so `history` alone (then a failed run's log);
/// a bare number leaves the repository to git; neither reads the folder's branch first. Follow-ups ask nothing, and no
/// host `git` is a `host` refusal naming the install.
final class NeedsTests: AgentCase {
    func testALinkCallsHistoryThenRunsAndNeverStatus() async throws {
        _ = try await perform(["url": "https://github.com/harbor/tidebook/pull/7/files"])
        XCTAssertEqual(git.calls, ["history", "runs 9002"])
        let history = git.inputs[0]
        XCTAssertEqual(history["owner"] as? String, "harbor")
        XCTAssertEqual(history["name"] as? String, "tidebook")
        XCTAssertEqual(history["number"] as? Int, 7)
        XCTAssertEqual(history["into"] as? String, support + "/github")
        XCTAssertEqual(Set(history.keys), ["action", "owner", "name", "number", "into"])
        let runs = git.inputs[1]
        XCTAssertEqual(runs["run"] as? Int, 9002)
        XCTAssertEqual(runs["watch"] as? Bool, false)
        XCTAssertEqual(runs["owner"] as? String, "harbor")

        // Follow-ups call none.
        _ = try await perform(["action": "decision", "url": Bench.pull, "decision": 2])
        _ = try await perform(["action": "iteration", "number": 7, "iteration": 1])
        XCTAssertEqual(git.calls, ["history", "runs 9002"])
        XCTAssertFalse(git.calls.contains("owners"))
    }

    func testANumberAloneLeavesTheRepositoryToGit() async throws {
        _ = try await perform(["number": 7])
        XCTAssertEqual(git.calls.first, "history")
        XCTAssertEqual(Set(git.inputs[0].keys), ["action", "number", "into"])
    }

    func testNeitherReadsTheFoldersBranchFirst() async throws {
        _ = try await perform([:])
        XCTAssertEqual(git.calls, ["status", "list", "history", "runs 9002"])
        let list = git.inputs[1]
        XCTAssertEqual(list["branch"] as? String, "batch-reads")
        XCTAssertEqual(list["what"] as? String, "pulls")
        XCTAssertEqual(git.inputs[2]["number"] as? Int, 7)
    }

    func testNoHostGitIsTheHostsAndAStatusRefusalIsTheCallers() async throws {
        let none = await refusal(["url": Bench.pull], host: host(agents: .some(nil)))
        XCTAssertEqual(none?.kind, .host)
        XCTAssertTrue(none?.description.contains("install `git` beside `prreview`") == true, "\(String(describing: none))")
        git.status = "status-not-a-repository.refusal"
        let status = await refusal([:])
        XCTAssertEqual(status?.kind, .call)
        XCTAssertTrue(status?.description.contains("The folder is not a git repository") == true, "\(String(describing: status))")
    }

    func testAFollowUpNeedsNoGitInstalled() async throws {
        _ = try await perform(["url": Bench.pull])
        let answer = try await perform(["action": "step", "url": Bench.pull, "step": 1], host: host(agents: .some(nil)))
        XCTAssertEqual((answer["step"] as? [String: Any])?["kind"] as? String, "opened")
    }

    func testAClosedPullRequestByItsLinkReadsTheSameWayThroughHistory() async throws {
        git.variant = "closed-unmerged"
        let answer = try await perform(["url": "https://github.com/harbor/tidebook/pull/7/files#discussion_r101"])
        let pull = try XCTUnwrap(answer["pull"] as? [String: Any])
        XCTAssertEqual(pull["state"] as? String, "closed")
        XCTAssertEqual((pull["ended"] as? [String: Any])?["how"] as? String, "closed")
        XCTAssertEqual(pull["branch"] as? String, "batch-reads", "the head branch is deleted; the name is still the pull request's")
        XCTAssertEqual((answer["focus"] as? [String: Any])?["decision"] as? Int, 3)
        XCTAssertEqual(git.calls, ["history", "runs 9002"])
        XCTAssertEqual(Set(git.inputs[0].keys), ["action", "owner", "name", "number", "into"], "the link's parts, never the link")
    }
}
