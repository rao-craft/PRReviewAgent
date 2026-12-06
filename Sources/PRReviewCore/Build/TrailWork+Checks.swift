//  WHAT: Checks: each commit's latest run of each name, its state, and the decisions found in the history of each check
//        name: one `transition` per red stretch (passed at the first green, or failing), with the last red's Actions
//        run read through git's `runs`, and one `rerun` per commit that went red and then green.

import Foundation

extension TrailWork {
    /// One run of a check on a commit, as the walk reads it.
    struct CheckRun {
        var name: String
        var state: CheckConclusion
        var at: String?
        var run: Int?
        var url: String?
        var source: String
        var actions: Bool
    }

    /// Every run of `sha` by name, oldest first.
    func runs(of sha: String) -> [String: [CheckRun]] {
        guard let entry = gathered.checks?.bySha[sha], entry.found != false else { return [:] }
        var out: [String: [CheckRun]] = [:]
        for run in entry.checkRuns ?? [] {
            let state = CheckConclusion(github: run.conclusion ?? run.status, running: run.conclusion == nil)
            let url = run.htmlUrl ?? run.detailsUrl
            let id = Self.actionsRun(run.detailsUrl) ?? Self.actionsRun(run.htmlUrl)
            let actions = run.app?.slug == "github-actions" && id != nil
            out[run.name, default: []].append(CheckRun(name: run.name, state: state, at: run.completedAt ?? run.startedAt,
                                                       run: actions ? id : nil, url: url, source: "check", actions: actions))
        }
        for status in entry.status?.statuses ?? [] {
            out[status.context, default: []].append(CheckRun(name: status.context, state: CheckConclusion(github: status.state),
                                                             at: status.createdAt, run: nil, url: status.targetUrl, source: "status",
                                                             actions: false))
        }
        for name in out.keys { out[name]!.sort { Dates.instant($0.at) < Dates.instant($1.at) } }
        return out
    }

    /// The latest run of each name, by name.
    func checks(of sha: String) -> [PRCheck]? {
        let all = runs(of: sha)
        guard !all.isEmpty else { return nil }
        return all.keys.sorted().compactMap { name in
            all[name]?.last.map { PRCheck(name: name, state: $0.state, at: $0.at, run: $0.run, url: $0.url, source: $0.source) }
        }
    }

    /// Any red → failure; else any pending → pending; else success; none without checks.
    static func state(_ checks: [PRCheck]?) -> CheckState {
        guard let checks, !checks.isEmpty else { return .none }
        if checks.contains(where: { $0.state.red }) { return .failure }
        if checks.contains(where: { $0.state == .pending }) { return .pending }
        return .success
    }

    /// The run id in `…/actions/runs/<id>/…`.
    static func actionsRun(_ url: String?) -> Int? {
        guard let url, let range = url.range(of: #"/actions/runs/([0-9]+)"#, options: .regularExpression) else { return nil }
        return Int(url[range].split(separator: "/").last ?? "")
    }

    func checkDecisions() async {
        let order = prCommits.filter { step(ofCommit: $0) != nil }
        var names: [String] = []
        for sha in order { for name in runs(of: sha).keys.sorted() where !names.contains(name) { names.append(name) } }
        for name in names {
            var red: [(sha: String, run: CheckRun)] = []
            for sha in order {
                guard let runs = runs(of: sha)[name], let latest = runs.last, let id = step(ofCommit: sha) else { continue }
                // A rerun: red, then a later green, on one commit.
                if latest.state.green, let failed = runs.dropLast().last(where: { $0.state.red }) {
                    var decision = DecisionDraft(kind: .checks, basis: .rerun, by: nil, step: id)
                    decision.outcome = [PROutcome(fact: .rerun, step: id, commit: String(sha.prefix(7)))]
                    decision.evidence = [failed, latest].map { run in
                        EvidenceDraft(step: id, at: run.at, source: PRSource(kind: run.source == "status" ? .status : .check, ref: name, url: run.url),
                                      quote: "\(name): \(run.state.rawValue)")
                    }
                    decision.steps = [id]
                    decisions.append(decision)
                }
                if latest.state.red {
                    red.append((sha, latest))
                } else if latest.state.green, !red.isEmpty {
                    await transition(name, red: red, green: id)
                    red = []
                }
            }
            if !red.isEmpty { await transition(name, red: red, green: nil) }
        }
    }

    /// One red stretch of `name`: opened at its first red, passed at `green` or failing.
    func transition(_ name: String, red: [(sha: String, run: CheckRun)], green: Int?) async {
        guard let first = red.first, let opened = step(ofCommit: first.sha), let last = red.last, let lastStep = step(ofCommit: last.sha) else { return }
        var decision = DecisionDraft(kind: .checks, basis: .transition, by: nil, step: opened)
        decision.outcome = [green.map { PROutcome(fact: .passed, step: $0) } ?? PROutcome(fact: .failing)]
        decision.steps = Array(lastStep...(green ?? steps.count))
        let index = decisions.count
        decisions.append(decision)
        let quote = "\(name): \(last.run.state.rawValue)"
        decisions[index].evidence.append(EvidenceDraft(step: lastStep, at: last.run.at,
                                                       source: PRSource(kind: last.run.source == "status" ? .status : .check, ref: name, url: last.run.url),
                                                       quote: quote))
        guard last.run.actions, let id = last.run.run else {
            pendingGaps.append((index, PRGap(kind: .notActions, said: name)))
            return
        }
        switch await runs(id) {
        case .read(let view):
            let run = view.run
            var lines: [String] = []
            for job in run?.jobs ?? [] {
                var line = "\(job.name): \(job.conclusion ?? "")"
                if let failed = job.failedSteps, !failed.isEmpty { line += " (" + failed.joined(separator: ", ") + ")" }
                lines.append(line)
            }
            if let log = view.log, !log.isEmpty { lines.append(log) }
            decisions[index].evidence.append(EvidenceDraft(step: lastStep, at: last.run.at,
                                                           source: PRSource(kind: .run, ref: String(id), url: run?.url ?? last.run.url),
                                                           quote: lines.joined(separator: "\n")))
        case .refused(let refusal):
            pendingGaps.append((index, PRGap(kind: .runUnread, said: "\(refusal.kind): " + refusal.reasons.joined(separator: " "))))
        }
    }
}
