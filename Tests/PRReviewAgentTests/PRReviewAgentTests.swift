import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The package as an app finds it: its word, phases, requirement, what it keeps, one lane, `git` needed, no guide and no
/// secret, and a summary and notes that say what it reads, never which action to call when.
final class PRReviewAgentTests: AgentCase {
    let package = AnyAgentPackage(PRReviewAgent.self)

    func testTheRecordIsFound() throws {
        let found = try XCTUnwrap(GraniteRoster.discovered().package("prreview"), "the record is in this test binary")
        XCTAssertEqual(found.module, "PRReviewAgent")
        XCTAssertEqual(found.summary, PRReviewAgent.summary)
    }

    func testTheStaticValues() {
        XCTAssertEqual(package.word, "prreview")
        XCTAssertEqual(package.phases, [.sourcing, .strategizing, .craft, .test])
        XCTAssertEqual(package.requires, [.internet])
        XCTAssertNotNil(package.keeps)
        XCTAssertEqual(package.lanes, 1)
        XCTAssertEqual(package.needs.map(\.word), ["git"])
        XCTAssertEqual(package.needs.first?.source, "https://github.com/rao-craft/GitAgent")
        XCTAssertEqual(package.guide, "")
        XCTAssertTrue(package.makes.isEmpty)
        XCTAssertTrue(package.takesDirectory)
        XCTAssertEqual(Set(package.fields.keys), ["action", "url", "number", "repository", "trail", "step", "decision", "iteration", "path",
                                                   "depth", "page", "directory"])
    }

    func testItDeclaresNoSecretAndAHostOfferingOneHandsTheRunNone() {
        XCTAssertTrue(package.secrets.isEmpty)
        let offered = AgentHost(support: support, secrets: AgentHostSecrets(["GH_TOKEN": "made-up-value"]))
        XCTAssertEqual(offered.holding(only: package.secrets.map(\.name)).secrets, [], "what AnyAgentPackage hands the run")
    }

    func testTheSummaryNamesNoDecisionKindAndNoSentencePairsAnActionWithAPhase() {
        // The kinds whose words are not also the sources the summary names (a review thread, a check, a request).
        for kind in [DecisionKind.rewrite, .drop, .revert, .sync, .text] {
            XCTAssertNil(package.summary.range(of: "\\b\(kind.rawValue)\\b", options: .regularExpression), kind.rawValue)
        }
        let phases = AgentPhase.allCases.map(\.rawValue)
        for text in [package.summary] + Array(package.fields.values) {
            for sentence in text.split(separator: ";") {
                let words = sentence.lowercased()
                let action = PRReviewAction.allCases.contains { words.contains("`\($0.rawValue)`") && $0 != .file }
                XCTAssertFalse(action && phases.contains { words.contains($0) }, String(sentence))
            }
        }
    }
}
