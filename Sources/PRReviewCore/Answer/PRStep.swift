//  WHAT: One step of the trail in full: what it was, when and on what basis, who, its iteration, its source, everything
//        it said, the checks, edits and comments it carries, the hunks it touched, what it mentions, the threads it
//        follows, and the decisions it is part of.

import Foundation

public struct PRStep: Codable, Sendable, Equatable {
    public var id: Int
    public var kind: StepKind
    /// ISO-8601, as GitHub or git gives it.
    public var at: String
    public var basis: StepBasis
    /// A login.
    public var by: String?
    /// A commit's git author name.
    public var author: String?
    public var iteration: Int
    public var source: PRSource
    /// The whole message, body or comment.
    public var said: String?
    /// Which part of `said` this page carries, when it is split.
    public var saidPart: PRPart?
    /// The title or base before.
    public var was: String?
    public var state: ReviewState?
    /// 40 hex.
    public var commit: String?
    public var parents: [String]?
    public var checks: [PRCheck]?
    public var edits: [PREdit]?
    public var comments: [PRReviewComment]?
    public var closes: [PRClosed]?
    public var hunks: [PRHunk]
    public var mentions: [PRMention]?
    public var follows: [Int]?
    public var decisions: [Int]

    public init(id: Int, kind: StepKind, at: String, basis: StepBasis, by: String? = nil, author: String? = nil, iteration: Int,
                source: PRSource, said: String? = nil, saidPart: PRPart? = nil, was: String? = nil, state: ReviewState? = nil,
                commit: String? = nil, parents: [String]? = nil, checks: [PRCheck]? = nil, edits: [PREdit]? = nil,
                comments: [PRReviewComment]? = nil, closes: [PRClosed]? = nil, hunks: [PRHunk] = [], mentions: [PRMention]? = nil,
                follows: [Int]? = nil, decisions: [Int] = []) {
        self.id = id; self.kind = kind; self.at = at; self.basis = basis; self.by = by; self.author = author; self.iteration = iteration
        self.source = source; self.said = said; self.saidPart = saidPart; self.was = was; self.state = state; self.commit = commit
        self.parents = parents; self.checks = checks; self.edits = edits; self.comments = comments; self.closes = closes
        self.hunks = hunks; self.mentions = mentions; self.follows = follows; self.decisions = decisions
    }
}
