import Foundation
import GraniteAgents
@testable import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// A private repository through git's sign-in: each reason git's `history` answers is a `reach` refusal carrying the reason
/// word, what the person does (git's page and code, or a token entered on git's ask), and the same call again. prreview adds
/// no interaction of its own; once the person has signed in, the same call builds.
final class SignInTests: AgentCase {
    func testEachReasonIsAReachRefusalWithTheSameCallAgain() async throws {
        let input: [String: Any] = ["url": "https://github.com/harbor/tidebook/pull/7"]
        let again = "{\"url\":\"https://github.com/harbor/tidebook/pull/7\"}"
        let rows: [(String, [String])] = [
            ("signed-out", ["(`signed-out`)", "https://github.com/login/device", "WDJB-MJHT"]),
            ("private-signed-in", ["(`private-or-missing`)", "gh as dev-one", "GH_TOKEN"]),
            ("token-refused", ["(`token-refused`)", "(401)", "a new GH_TOKEN"]),
        ]
        for (variant, words) in rows {
            git.variant = variant
            let refusal = await self.refusal(input)
            XCTAssertEqual(refusal?.kind, .reach, variant)
            let reason = refusal?.reasons.first ?? ""
            for word in words { XCTAssertTrue(reason.contains(word), "\(variant): \(reason)") }
            XCTAssertTrue(reason.hasSuffix("call prreview again with \(again)."), "\(variant): \(reason)")
            XCTAssertEqual(refusal?.reasons.count, 1)
        }
        XCTAssertEqual(git.calls, ["history", "history", "history"])
    }

    func testOnceSignedInTheSameCallBuildsAndCarriesNoInteractionOfItsOwn() async throws {
        let input: [String: Any] = ["url": "https://github.com/harbor/tidebook/pull/7#pullrequestreview-301"]
        git.variant = "signed-out"
        _ = await refusal(input)
        git.variant = "base"
        let answer = try await perform(input)
        XCTAssertNil(answer["interactions"], "the sign-in is git's to show")
        XCTAssertEqual((answer["pull"] as? [String: Any])?["state"] as? String, "merged")
        XCTAssertEqual((answer["focus"] as? [String: Any])?["decision"] as? Int, 4)
        XCTAssertEqual(git.calls, ["history", "history", "runs 9002"])
    }

    func testGitsOwnRefusalsKeepTheirKind() async throws {
        for (variant, kind) in [("saml", AgentRefusal.Kind.reach), ("no-pull", .call), ("rate-limit", .reach)] {
            git.variant = variant
            let refusal = await self.refusal(["url": Bench.pull])
            XCTAssertEqual(refusal?.kind, kind, variant)
            XCTAssertTrue(refusal?.reasons.first?.hasPrefix("`git` refused `history` (\(kind.rawValue)): ") == true, variant)
        }
    }

    func testTheAskCarriesNoLinkAndNoToken() throws {
        let fields = ["url", "token", "GH_TOKEN", "secret"]
        let asks = [GitAsk(action: "history", owner: "harbor", name: "tidebook", number: 7, into: support + "/github"),
                    GitAsk(action: "runs", host: "github", owner: "harbor", name: "tidebook", run: 9002, watch: false)]
        for ask in asks {
            let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(ask)) as? [String: Any]
            for field in fields { XCTAssertNil(object?[field], field) }
        }
        let names = Mirror(reflecting: asks[0]).children.compactMap(\.label)
        XCTAssertFalse(names.contains { fields.contains($0) }, "GitAsk has no such field at all")
    }
}
