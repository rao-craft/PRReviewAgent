import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The five actions as Granite reads them: declared from the run's own tables, with no declaration problem, the line a host
/// shows, and every answer of every action in every phase held to them at Granite's one door.
final class PRReviewActionsTests: AgentCase {
    let package = AnyAgentPackage(PRReviewAgent.self)

    func testTheDeclarationHasNoProblemAndIsTheCoresTable() {
        XCTAssertEqual(AgentActionCheck.problems(of: PRReviewAgent.self), [])
        XCTAssertEqual(package.actions.map(\.name), PRReviewAction.allCases.map(\.rawValue))
        XCTAssertTrue(package.actions.allSatisfy { $0.effect == .looks })
        XCTAssertEqual(package.actions[0].defaultIn, [.sourcing, .strategizing, .craft, .test])
        XCTAssertTrue(package.actions.dropFirst().allSatisfy { $0.defaultIn.isEmpty })
        for (declared, action) in zip(package.actions, PRReviewAction.allCases) {
            XCTAssertEqual(declared.reads, action.reads.map(\.rawValue))
            XCTAssertEqual(declared.required, action.requires.map(\.rawValue))
            XCTAssertEqual(declared.gives, action.gives.map(\.stringValue))
            XCTAssertEqual(declared.mayGive, action.mayGive.map(\.stringValue))
            XCTAssertTrue(declared.reads?.contains("url") == true, "every action reads `url`")
        }
        XCTAssertEqual(package.actions.filter { $0.mayGive.contains("focus") }.map(\.name), ["trail"])
    }

    func testTheOutputIsTheFactsKeysBesidePathsAndHasNoStops() {
        let keys = Set(package.output.fields.map(\.name))
        XCTAssertEqual(keys, Set(PRReviewFacts.CodingKeys.allCases.map(\.stringValue)).subtracting(AgentAnswerStandard.reserved))
        XCTAssertEqual(GraniteSchema.stops(of: PRReviewResult.self), [])
    }

    func testTheLineAHostShows() {
        XCTAssertEqual(AgentActionStatement.line(package), "Actions, by `action` (left out, the phase's default): trail (looks; default in sourcing, strategizing, craft, test; gives trail, pull, iterations, decisions, gaps, steps, files, more?, focus?); step(step) (looks; gives trail, step, gaps, more?); decision(decision) (looks; gives trail, decision, gaps, more?); file(path) (looks; gives trail, file, gaps, more?); iteration(iteration) (looks; gives trail, iteration, gaps, more?).")
    }

    func testEveryActionsAnswerInEveryPhasePassesTheChecks() async throws {
        let url = Bench.pull + "#discussion_r101"
        let calls: [[String: Any]] = [
            ["url": url],
            ["action": "step", "url": url, "step": 9],
            ["action": "decision", "url": url, "decision": 3],
            ["action": "file", "url": url, "path": "src/reader.swift"],
            ["action": "iteration", "url": url, "iteration": 2],
        ]
        for phase in [AgentPhase.sourcing, .strategizing, .craft, .test] {
            for input in calls {
                var answer = try await perform(input, host: host(phase: phase))
                // `format` and `agent` are the runner's stamp, laid on after the run answers.
                for key in AgentAnswerStandard.stamped { answer[key] = nil }
                let json = try XCTUnwrap(AgentJSON(data: JSONSerialization.data(withJSONObject: answer)))
                guard case .object(let object) = json else { return XCTFail("not an object") }
                XCTAssertEqual(AgentAnswerCheck.problems(in: object, word: "prreview", makes: [], directory: FixtureRepo.shared.work,
                                                         quiet: phase.changes ? nil : phase), [], "\(phase) \(input)")
                XCTAssertEqual(AgentAnswerCheck.actionProblems(in: object, word: "prreview", actions: package.actions, output: package.output,
                                                               named: input["action"] as? String, phase: phase, phases: package.phases,
                                                               directory: FixtureRepo.shared.work), [], "\(phase) \(input)")
                XCTAssertEqual(answer["paths"] as? [String], [])
                XCTAssertNil(answer["notes"])
                XCTAssertEqual(answer["action"] as? String, input["action"] as? String ?? "trail")
                let size = try JSONSerialization.data(withJSONObject: answer, options: [.sortedKeys, .withoutEscapingSlashes]).count
                XCTAssertLessThanOrEqual(size, Pages.budget, "\(input)")
            }
        }
        XCTAssertEqual(git.calls, Array(repeating: ["history", "runs 9002"], count: 4).flatMap { $0 },
                       "a `trail` call by link reads the pull request again; every other action reads the kept trail")
    }

    func testABrokenAnswerIsRefused() {
        let broken: [String: AgentJSON] = ["action": .string("step"), "paths": .array([]), "trail": .object([:]), "gaps": .array([])]
        let problems = AgentAnswerCheck.actionProblems(in: broken, word: "prreview", actions: package.actions, output: package.output,
                                                       named: "step", phase: .sourcing, phases: package.phases, directory: nil)
        XCTAssertTrue(problems.contains("`step` gives `step`, and the answer carries none"), "\(problems)")
    }
}
