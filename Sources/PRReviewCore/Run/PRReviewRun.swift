//  WHAT: One call, start to answer: the action (bare is `trail`), the fields it reads, the support folder, the link
//        parsed and held against `number`, `repository` and `trail`; then a build for a `trail` call with no `trail`
//        id, or a read of the kept trail for every other call, cut to the page asked for.
//  PIN:  EVERY GITHUB READ IS GIT'S (2026-12-06). A build calls git's `history` once; prreview itself runs only git,
//        locally, on the store `history` fetched. A follow-up calls nothing and reads only what was kept.

import Foundation

public struct PRReviewRun: Sendable {
    /// `ProcessRunner()` in the agent; a logging runner in tests.
    public var runner: any CommandRunning
    /// The host's `git` agent.
    public var reading: any RepositoryReading
    public var limits: PRReviewLimits
    public var note: @Sendable (String) -> Void

    public init(runner: any CommandRunning = ProcessRunner(), reading: any RepositoryReading, limits: PRReviewLimits = PRReviewLimits(),
                note: @escaping @Sendable (String) -> Void = { _ in }) {
        self.runner = runner; self.reading = reading; self.limits = limits; self.note = note
    }

    public func run(_ call: PRReviewRequest) async throws -> PRReviewFacts {
        let action = call.action ?? .bare(in: call.moment)
        let request = call.reading(action)
        guard let support = request.support else {
            throw PRReviewError(.host, "prreview keeps each trail, and the copy of the repository's history git reads for it, in a folder its host gives it, and this host gave none.")
        }
        var link: PullLink?
        if let url = request.url {
            let parsed = try PullLink.parse(url)
            if let number = request.number, number != parsed.number {
                throw PRReviewError.call("`url` names \(parsed.said), and `number` names #\(number): give one.")
            }
            if let repository = request.repository {
                guard let named = RepoName.parse(repository) else { throw PRReviewError.call("`repository` reads \(repository): give it as `owner/name`.") }
                if !named.same(as: parsed.repository) {
                    throw PRReviewError.call("`url` names \(parsed.said), and `repository` names \(named): give one.")
                }
            }
            link = parsed
        }
        if action == .trail, request.trail == nil {
            return try await build(request, link: link, support: support)
        }
        return try await kept(request, action: action, link: link, store: TrailStore(support: support))
    }

    /// The page asked for, with `more` when there are several.
    static func page(_ pages: [PRReviewFacts], _ page: Int?) throws -> PRReviewFacts {
        let asked = page ?? 1
        guard asked >= 1, asked <= pages.count else {
            throw PRReviewError.call("This answer has \(pages.count) pages, and the call asked for page \(asked).")
        }
        return pages[asked - 1]
    }
}
