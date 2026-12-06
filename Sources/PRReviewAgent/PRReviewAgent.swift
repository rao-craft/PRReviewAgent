//  WHAT: A GitHub pull request's whole history as a Granite agent package: every pushed iteration (with git's
//        range-diff between them), commit, review, thread, comment, edit, check and event in one ordered trail of
//        steps; the decisions found in it by fixed rules; the final diff by file; each quoted from its source with the
//        hunks it touched. A pull request of any state, named by number or by link. Its five actions are declared
//        from the run's own tables (`PRReviewActions`).
//  IN:   Input: the action, `url` or `number`/`repository`, `trail`, a unit id, `depth`, `page`. From the host: its
//        folder, the phase, `support`, and the `git` agent.
//  OUT:  PRReviewResult: `paths: []`, the action, and the keys its action gives. No file, no notes.
//  PIN:  EVIDENCE, NEVER A REASON. Every string is a quote of its source, an id, a name, a path, a sha, a time or a
//        declared word; Craft's model says what it means.
//  PIN:  NOTHING CHANGES. Every action looks, in every phase. Nothing is read in the host's folder for it but what
//        GitAgent reads there (`status`, `list`, a bare number's remote); prreview writes only under `support`.
//  PIN:  EVERY GITHUB READ IS GIT'S (2026-12-06). prreview runs no `gh`, no `curl` and no git transport, declares no
//        secret and is handed none. `git`'s `history` signs in (gh's login, a GH_TOKEN kept for git, or anonymously)
//        and fetches into `support/github`; prreview's own git reads that store with `-c protocol.allow=never`.
//  PIN:  FOLLOW-UPS CALL NOTHING. A call with `trail`, and every action but `trail`, reads the kept trail alone.
//  PIN:  A CALL THAT DOES NOT ANSWER ENDS. 120 s for each git read, then a refusal of kind `reach` naming the command
//        and the step; `history` ends by GitAgent's own limits.

import Foundation
import GraniteAgents
import PRReviewCore

public struct PRReviewAgent: GraniteAgentPackage {
    public struct Input: Codable, Sendable {
        /// What to read. Left out, the phase's default.
        public var action: PRReviewAction?
        /// The pull request's link, or `owner/name#7`.
        public var url: String?
        public var number: Int?
        /// `owner/name` on GitHub.
        public var repository: String?
        /// A kept trail's id.
        public var trail: String?
        public var step: Int?
        public var decision: Int?
        public var iteration: Int?
        public var path: String?
        public var depth: Int?
        public var page: Int?
        /// The folder; the host's own when left out.
        public var directory: String?

        public init(action: PRReviewAction? = nil, url: String? = nil, number: Int? = nil, repository: String? = nil, trail: String? = nil,
                    step: Int? = nil, decision: Int? = nil, iteration: Int? = nil, path: String? = nil, depth: Int? = nil, page: Int? = nil,
                    directory: String? = nil) {
            self.action = action; self.url = url; self.number = number; self.repository = repository; self.trail = trail; self.step = step
            self.decision = decision; self.iteration = iteration; self.path = path; self.depth = depth; self.page = page; self.directory = directory
        }
    }

    public typealias Event = PRReviewFrame
    public typealias Output = PRReviewResult
    public typealias Compute = Void

    public static let word = "prreview"
    public static let summary = "reads a GitHub pull request's whole history, open, draft, closed or merged, named by number or by link (every pushed iteration, commit, review, thread, comment, edit, check and event), into one ordered trail of steps, the decisions found in it by fixed rules, and its final diff by file, each quoted from its source with the diff hunks it touched."
    public static let fields = [
        "action": "what to read; left out, the phase's default",
        "url": "the pull request's link on github.com (`https://github.com/owner/name/pull/7`, with any tail such as `/files` or `#discussion_r…`), or `owner/name#7`; it is read whatever the folder is, and a tail or fragment that names a commit, a file line, a review or a comment is answered as `focus`",
        "number": "the pull request's number; left out with no `url`, the open pull request of the folder's branch",
        "repository": "`owner/name` on GitHub, with `number`; left out, the folder's remote",
        "trail": "`trail.id` from an earlier answer: read from that kept trail, with nothing fetched",
        "step": "a step's id in the trail",
        "decision": "a decision's id in the trail",
        "iteration": "an iteration's number in the trail",
        "path": "a file of the final diff, as `files` lists it",
        "depth": "for `file`: how many earlier commits of the base to read for each replaced range (`git log -L`); left out, none",
        "page": "the page `more` names",
        "directory": "the folder; the host's own when left out",
    ]
    public static let guide = ""
    public static let phases: [AgentPhase] = [.sourcing, .strategizing, .craft, .test]
    public static let requires: [AgentRequirement] = [.internet]
    public static let needs = [
        AgentNeed(word: "git", why: "reads the pull request's GitHub records and pushed commits into prreview's support folder (`history`), signed in through gh, a GH_TOKEN kept for git, or anonymously; says which repository the folder is and a branch's open pull request; reads a failed run's jobs and log",
                  source: "https://github.com/rao-craft/GitAgent"),
    ]
    public static let keeps: String? = "each pull request's trail by its head commit, and the GitHub records and copy of each repository's history git reads for it, on this Mac only"
    /// Two calls would race on one repository's store and one pull request's records.
    public static let lanes: Int? = 1
    /// What each call reads and gives, read off the run's own table.
    public static let actions = PRReviewActions.all

    public static func output(from events: [PRReviewFrame]) -> PRReviewResult? { events.compactMap(\.result).last }

    public init() {}

    public func run(_ input: Input, context: Context) -> AsyncThrowingStream<PRReviewFrame, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    continuation.yield(.answered(try await Self.perform(input, host: context.host)))
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// The whole call: the request with what the host said beside it, the run over the host's `git`, the answer.
    public static func perform(_ input: Input, host: AgentHost, runner: any CommandRunning = ProcessRunner(),
                               limits: PRReviewLimits = PRReviewLimits()) async throws -> PRReviewResult {
        let request = PRReviewRequest(action: input.action, url: input.url, number: input.number, repository: input.repository, trail: input.trail,
                                      step: input.step, decision: input.decision, iteration: input.iteration, path: input.path,
                                      depth: input.depth, page: input.page, directory: input.directory ?? host.directory,
                                      moment: host.phase.flatMap { PRMoment(rawValue: $0.rawValue) }, support: host.support)
        let run = PRReviewRun(runner: runner, reading: GitNeed(host: host), limits: limits, note: host.note)
        return PRReviewResult(facts: try await run.run(request))
    }
}
