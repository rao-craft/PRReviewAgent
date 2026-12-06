//  WHAT: The tests' `git` agent as a host serves it: an `AgentHostAgents` with `words == ["git"]` that keeps every input
//        and answers by `action`: `history` from a recorded variant (its store built by FakeHistory) or that variant's
//        `.refusal.json` thrown as the host throws an agent's refusal; `status`, `list` and `runs` from
//        `Tests/Fixtures/git/`. Any other action is kept as unexpected and refused.

import Foundation
import GraniteAgents
import PRReviewCore
import PRReviewTestSupport

final class StandInGit: AgentHostAgents, @unchecked Sendable {
    private let lock = NSLock()
    private var _inputs: [[String: Any]] = []
    private var _variant: String
    let support: String
    var status = "status"
    var pulls = "pulls"
    var runs: [Int: String] = [9002: "run-9002"]

    init(variant: String = "base", support: String) {
        _variant = variant
        self.support = support
    }

    var words: [String] { ["git"] }

    var variant: String {
        get { lock.withLock { _variant } }
        set { lock.withLock { _variant = newValue } }
    }

    /// Every input, decoded.
    var inputs: [[String: Any]] { lock.withLock { _inputs } }

    /// Each call's action, and for `runs` its run.
    var calls: [String] {
        inputs.map { input in
            let action = input["action"] as? String ?? "?"
            return action == "runs" ? "runs \(input["run"] as? Int ?? 0)" : action
        }
    }

    func call(_ word: String, input: Data) async throws -> Data {
        let object = (try JSONSerialization.jsonObject(with: input) as? [String: Any]) ?? [:]
        lock.withLock { _inputs.append(object) }
        let action = object["action"] as? String ?? ""
        let fixture = FixtureRepo.shared
        switch action {
        case "history":
            let variant = self.variant
            let refusal = FakeHistory.folder + "/\(variant).refusal.json"
            if FileManager.default.fileExists(atPath: refusal) { throw try Self.refused(refusal) }
            let into = object["into"] as? String ?? ""
            _ = try FakeHistory.serve(variant, into: into, support: support)
            return Data(try FakeHistory.answerText(variant, into: into, support: support).utf8)
        case "status": return try answer(status)
        case "list": return try answer(pulls)
        case "runs":
            guard let file = runs[object["run"] as? Int ?? 0] else {
                throw AgentHostError.agent(word: "git", refusal: AgentRefusal(.call, "No such run."), message: "No such run.")
            }
            return try answer(file)
        default:
            throw AgentHostError.agent(word: "git", refusal: AgentRefusal(.call, "unexpected action \(action)"), message: "unexpected action \(action)")
        }
    }

    func answer(_ name: String) throws -> Data {
        let folder = FixtureRepo.fixtures + "/git/"
        if name.hasSuffix(".refusal") { throw try Self.refused(folder + name + ".json") }
        return Data(FixtureRepo.shared.substitute(try String(contentsOfFile: folder + name + ".json", encoding: .utf8), into: "", support: support).utf8)
    }

    static func refused(_ path: String) throws -> AgentHostError {
        struct Recorded: Decodable { var kind: String; var reasons: [String] }
        let recorded = try JSONDecoder().decode(Recorded.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let refusal = AgentRefusal(AgentRefusal.Kind(rawValue: recorded.kind) ?? .host, recorded.reasons)
        return AgentHostError.agent(word: "git", refusal: refusal, message: refusal.description)
    }
}
