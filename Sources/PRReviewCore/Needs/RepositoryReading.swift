//  WHAT: What prreview asks the `git` agent, as a protocol with no Granite in it: which repository and branch the folder
//        is, a branch's open pull request, a pull request's whole history fetched into a folder of prreview's own, and a
//        failed run's jobs and log. The agent's `GitNeed` answers it through the host; a test's stand-in answers it from
//        recordings; anything that writes `history`'s records and store will do.
//  PIN:  EVERY GITHUB READ IS GIT'S (2026-12-06). Nothing here carries a token, and nothing prreview runs itself reaches
//        GitHub: `history` signs in (gh's login, a GH_TOKEN kept for git, or anonymously) and fetches.

import Foundation

public protocol RepositoryReading: Sendable {
    /// `{"action":"status"}`: the folder's repository, host and branch.
    func status() async throws -> GitStatusView
    /// `{"action":"list","what":"pulls",…,"branch":…}`: the branch's open pull requests.
    func openPulls(owner: String, name: String, branch: String) async throws -> GitPullsView
    /// `{"action":"history",…,"into":…}`: the pull request's records and store, and how GitHub was read.
    func history(_ ask: HistoryAsk) async throws -> GitHistoryView
    /// `{"action":"runs",…,"run":id,"watch":false}`: a run's jobs, failed steps and the end of its log.
    func run(owner: String, name: String, id: Int) async throws -> GitRunView
}
