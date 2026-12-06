//  WHAT: The core's `RepositoryReading`, answered by the host's `git` agent: `status`, `list` of a branch's open pull
//        requests, `history` into prreview's support folder, and `runs` of one failed run (never watched). The agents
//        are asked for only when a call is made, so a follow-up that calls nothing needs no `git` installed.
//  PIN:  A REFUSAL STAYS GIT'S. What GitAgent refuses comes back as a `NeedRefusal` with its kind and words; the run says
//        it as git's. No `git` on the host is Granite's own `noAgent`, a `host` refusal naming the install.

import Foundation
import GraniteAgents
import PRReviewCore

struct GitNeed: RepositoryReading {
    let host: AgentHost

    func status() async throws -> GitStatusView {
        try await call(GitAsk(action: "status"), step: "status", as: GitStatusView.self)
    }

    func openPulls(owner: String, name: String, branch: String) async throws -> GitPullsView {
        try await call(GitAsk(action: "list", host: "github", owner: owner, name: name, branch: branch, what: "pulls"), step: "list",
                       as: GitPullsView.self)
    }

    func history(_ ask: HistoryAsk) async throws -> GitHistoryView {
        try await call(GitAsk(action: "history", owner: ask.owner, name: ask.name, number: ask.number, into: ask.into), step: "history",
                       as: GitHistoryView.self)
    }

    func run(owner: String, name: String, id: Int) async throws -> GitRunView {
        try await call(GitAsk(action: "runs", host: "github", owner: owner, name: name, run: id, watch: false), step: "runs", as: GitRunView.self)
    }

    func call<T: Decodable>(_ ask: GitAsk, step: String, as type: T.Type) async throws -> T {
        let agents = try host.agents(for: PRReviewAgent.word, needing: "git")
        do {
            return try await agents.call("git", input: ask, as: T.self)
        } catch AgentHostError.agent(_, let refusal, let message) {
            if refusal == nil, step == "history" { throw PRReviewFault("git's `history` answer does not read as `git-history/1`: \(message)") }
            throw NeedRefusal(step: step, kind: refusal?.kind.rawValue ?? "host", reasons: refusal?.reasons ?? [message])
        }
    }
}
