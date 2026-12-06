//  WHAT: What a link's fragment or tail resolves against without the records: each review comment's thread, step and
//        anchored hunk, each issue comment's step, each review's step and request, and each commit's step and iteration.

import Foundation

public struct KeptAnchors: Codable, Sendable, Equatable {
    public struct Comment: Codable, Sendable, Equatable {
        public var step: Int
        public var decision: Int?
        public var hunk: Int?
        public init(step: Int, decision: Int?, hunk: Int?) { self.step = step; self.decision = decision; self.hunk = hunk }
    }
    public struct Issue: Codable, Sendable, Equatable {
        public var step: Int
        public init(step: Int) { self.step = step }
    }
    public struct Review: Codable, Sendable, Equatable {
        public var step: Int
        public var decision: Int?
        public init(step: Int, decision: Int?) { self.step = step; self.decision = decision }
    }
    public struct Commit: Codable, Sendable, Equatable {
        public var step: Int
        public var iteration: Int
        public init(step: Int, iteration: Int) { self.step = step; self.iteration = iteration }
    }

    /// By review comment id.
    public var comments: [String: Comment]
    /// By issue comment id.
    public var issueComments: [String: Issue]
    /// By review id.
    public var reviews: [String: Review]
    /// By sha40.
    public var commits: [String: Commit]

    public init(comments: [String: Comment] = [:], issueComments: [String: Issue] = [:], reviews: [String: Review] = [:],
                commits: [String: Commit] = [:]) {
        self.comments = comments; self.issueComments = issueComments; self.reviews = reviews; self.commits = commits
    }
}
