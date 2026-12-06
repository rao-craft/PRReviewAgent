import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// One public merged pull request read for real, through a built GitAgent runner that has `history`, into a temporary
/// support folder: what the recordings cannot settle (the edit diffs' shape, fetch by sha of a force-pushed commit, the
/// timeline's fields, GraphQL cost). Gated (`PRREVIEW_LIVE=1`, `PRREVIEW_GIT_RUNNER`, `PRREVIEW_LIVE_PR`); read only.
final class PRReviewLiveTests: XCTestCase {
    func testAPublicMergedPullRequestReadsThroughARealGit() async throws {
        let environment = ProcessInfo.processInfo.environment
        try XCTSkipUnless(environment["PRREVIEW_LIVE"] == "1", "set PRREVIEW_LIVE=1, PRREVIEW_GIT_RUNNER and PRREVIEW_LIVE_PR to read a real pull request")
        let runner = try XCTUnwrap(environment["PRREVIEW_GIT_RUNNER"], "a built GitAgent runner with `history`")
        let link = try XCTUnwrap(environment["PRREVIEW_LIVE_PR"], "a link to a public merged pull request")
        let support = try FixtureRepo.temporary("live-support")
        let git = LiveGit(process: AgentProcess(executable: URL(fileURLWithPath: runner)), support: support)
        let host = AgentHost(phase: .sourcing, support: support, agents: git)
        let result = try await PRReviewAgent.perform(.init(url: link), host: host)
        XCTAssertEqual(result.facts.pull?.state, .merged)
        XCTAssertFalse(result.facts.steps?.isEmpty ?? true)
        let page = try await PRReviewAgent.perform(.init(action: .decision, url: link, decision: 1), host: AgentHost(support: support))
        XCTAssertNotNil(page.facts.decision)
    }
}

/// A real GitAgent runner as the host's `git`.
struct LiveGit: AgentHostAgents {
    let process: AgentProcess
    let support: String
    var words: [String] { ["git"] }
    func call(_ word: String, input: Data) async throws -> Data {
        try await process.perform(word: word, input: input, host: AgentHost(support: support))
    }
}
