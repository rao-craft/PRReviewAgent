import Foundation
import GraniteAgents
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The package installed as Granite's `AgentInstaller` installs it (a runner built in release, in a temporary folder that
/// is no shelf of the person's) and asked over the wire in a process of its own, its `git` calls coming back to this host,
/// which serves them from the recordings. Gated (`PRREVIEW_BUILD=1`): the build takes minutes.
final class PRReviewBuildTests: XCTestCase {
    func testTheInstalledRunnerDescribesFiveActionsAndReadsByLinkOverTheWire() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["PRREVIEW_BUILD"] == "1", "set PRREVIEW_BUILD=1 to install and run the agent")
        let shelf = URL(fileURLWithPath: try FixtureRepo.temporary("shelf"))
        // A copy, as a host installs from a clone: `swift test` holds this package's own folder.
        let source = URL(fileURLWithPath: try FixtureRepo.temporary("source")).appendingPathComponent("PRReviewAgent")
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        let root = URL(fileURLWithPath: FixtureRepo.repositoryRoot)
        for item in ["Package.swift", "Package.resolved", "Sources", "Tests"] where FileManager.default.fileExists(atPath: root.appendingPathComponent(item).path) {
            try FileManager.default.copyItem(at: root.appendingPathComponent(item), to: source.appendingPathComponent(item))
        }
        let installation = try await AgentInstaller(folder: shelf).install(.path(source.path))
        XCTAssertEqual(installation.name, "PRReviewAgent")
        let executable = AgentShelf(folder: shelf).executable(of: installation)
        let tripwire = try Tripwire()
        var environment = ProcessInfo.processInfo.environment
        for (key, value) in tripwire.environment { environment[key] = value }
        let process = AgentProcess(executable: executable, environment: environment)
        let entries = try await process.describe()
        XCTAssertEqual(entries.map(\.word), ["prreview"])
        XCTAssertEqual(entries.first?.actions?.map(\.name), ["trail", "step", "decision", "file", "iteration"])
        XCTAssertEqual(entries.first?.needs?.map(\.word), ["git"])
        XCTAssertEqual(AgentActionCheck.problems(try XCTUnwrap(entries.first)), [])

        let support = try FixtureRepo.temporary("wire-support")
        let git = StandInGit(support: support)
        let host = AgentHost(directory: FixtureRepo.shared.work, phase: .sourcing, support: support, agents: git)
        func call(_ input: [String: Any]) async throws -> [String: Any] {
            let data = try await process.perform(word: "prreview", input: JSONSerialization.data(withJSONObject: input), host: host)
            return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        }
        let trail = try await call(["url": Bench.pull + "/files#discussion_r101"])
        XCTAssertEqual((trail["focus"] as? [String: Any])?["decision"] as? Int, 3)
        XCTAssertEqual((trail["pull"] as? [String: Any])?["state"] as? String, "merged")
        let id = try XCTUnwrap((trail["trail"] as? [String: Any])?["id"] as? String)
        let decision = try await call(["action": "decision", "trail": id, "decision": 3])
        XCTAssertEqual((decision["decision"] as? [String: Any])?["kind"] as? String, "thread")
        let step = try await call(["action": "step", "url": Bench.pull, "step": 16])
        XCTAssertEqual((step["step"] as? [String: Any])?["kind"] as? String, "force-push")
        XCTAssertEqual(git.calls, ["history", "runs 9002"], "the follow-ups read the kept trail")

        git.variant = "private-signed-in"
        do {
            _ = try await call(["url": "https://github.com/harbor/tidebook/pull/7"])
            XCTFail("a private repository with no token answered")
        } catch AgentRemoteError.refused(_, let refusal, _) {
            XCTAssertEqual(refusal.kind, .reach, "\(refusal)")
            XCTAssertTrue(refusal.description.contains("(`private-or-missing`)"), "\(refusal)")
        }
        XCTAssertEqual(tripwire.tripped, "")
    }
}
