//  WHAT: What every agent suite shares: a support folder, the tripwire's PATH set for the test process (so a run made
//        through `AnyAgentPackage`, whose runner reads the process's environment, finds only the tripwire's `gh` and
//        `curl`), a stand-in `git`, and a call through the package's one door.

import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

class AgentCase: XCTestCase {
    var tripwire: Tripwire!
    var support: String!
    var git: StandInGit!
    private var saved: [String: String?] = [:]

    override func setUpWithError() throws {
        tripwire = try Tripwire()
        support = try FixtureRepo.temporary("agent-support")
        git = StandInGit(support: support)
        for (key, value) in tripwire.environment where key == "PATH" || key == "PRREVIEW_TRIPWIRE" {
            saved[key] = ProcessInfo.processInfo.environment[key]
            setenv(key, value, 1)
        }
    }

    override func tearDown() {
        XCTAssertEqual(tripwire?.tripped, "", "prreview ran gh or curl")
        for (key, value) in saved {
            if let value { setenv(key, value, 1) } else { unsetenv(key) }
        }
        saved = [:]
    }

    func host(phase: AgentPhase? = nil, agents: (any AgentHostAgents)?? = nil, secrets: AgentHostSecrets = .none) -> AgentHost {
        AgentHost(directory: FixtureRepo.shared.work, phase: phase, support: support, agents: agents ?? git, secrets: secrets)
    }

    /// One call through `AnyAgentPackage.perform`, its answer as an object.
    func perform(_ input: [String: Any], host: AgentHost? = nil) async throws -> [String: Any] {
        let data = try await AnyAgentPackage(PRReviewAgent.self).perform(JSONSerialization.data(withJSONObject: input), host: host ?? self.host())
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    /// The refusal a call ends with.
    func refusal(_ input: [String: Any], host: AgentHost? = nil, file: StaticString = #filePath, line: UInt = #line) async -> AgentRefusal? {
        do {
            _ = try await perform(input, host: host)
            XCTFail("answered \(input)", file: file, line: line)
            return nil
        } catch {
            guard let refusal = AgentRefusal.of(error) else {
                XCTFail("a fault, not a refusal: \(error)", file: file, line: line)
                return nil
            }
            return refusal
        }
    }
}
