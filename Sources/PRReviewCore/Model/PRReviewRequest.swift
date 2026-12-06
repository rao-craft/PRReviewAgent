//  WHAT: One call as the run reads it: the action and its fields as the call gave them, and beside them what the host
//        said: the phase, its folder, and the support folder it keeps for prreview.

import Foundation

public struct PRReviewRequest: Sendable, Equatable {
    public var action: PRReviewAction?
    public var url: String?
    public var number: Int?
    public var repository: String?
    public var trail: String?
    public var step: Int?
    public var decision: Int?
    public var iteration: Int?
    public var path: String?
    public var depth: Int?
    public var page: Int?
    /// The host's folder: where a bare number's remote and a branch are read, by GitAgent.
    public var directory: String?
    /// The phase the call was made in.
    public var moment: PRMoment?
    /// The folder the host keeps for prreview.
    public var support: String?

    public init(action: PRReviewAction? = nil, url: String? = nil, number: Int? = nil, repository: String? = nil, trail: String? = nil,
                step: Int? = nil, decision: Int? = nil, iteration: Int? = nil, path: String? = nil, depth: Int? = nil, page: Int? = nil,
                directory: String? = nil, moment: PRMoment? = nil, support: String? = nil) {
        self.action = action; self.url = url; self.number = number; self.repository = repository; self.trail = trail
        self.step = step; self.decision = decision; self.iteration = iteration; self.path = path; self.depth = depth; self.page = page
        self.directory = directory; self.moment = moment; self.support = support
    }

    /// The call handed only the fields `action` reads, as GitAgent hands each action its own. `action` itself stays as
    /// the call gave it, so `given` says the call again as it was made.
    public func reading(_ action: PRReviewAction) -> PRReviewRequest {
        let reads = Set(action.reads)
        var out = self
        if !reads.contains(.url) { out.url = nil }
        if !reads.contains(.number) { out.number = nil }
        if !reads.contains(.repository) { out.repository = nil }
        if !reads.contains(.trail) { out.trail = nil }
        if !reads.contains(.step) { out.step = nil }
        if !reads.contains(.decision) { out.decision = nil }
        if !reads.contains(.iteration) { out.iteration = nil }
        if !reads.contains(.path) { out.path = nil }
        if !reads.contains(.depth) { out.depth = nil }
        if !reads.contains(.page) { out.page = nil }
        return out
    }

    /// The fields the call gave, `directory` left out, as canonical JSON: what a refusal hands back so the model can
    /// make the same call again.
    public var given: String {
        struct Given: Encodable {
            var action: String?, url: String?, number: Int?, repository: String?, trail: String?, step: Int?, decision: Int?
            var iteration: Int?, path: String?, depth: Int?, page: Int?
        }
        let given = Given(action: action?.rawValue, url: url, number: number, repository: repository, trail: trail, step: step,
                          decision: decision, iteration: iteration, path: path, depth: depth, page: page)
        return CanonicalJSON.string(given)
    }
}
