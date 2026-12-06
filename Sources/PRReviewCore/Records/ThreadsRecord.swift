//  WHAT: GraphQL `GitHistoryThreads`: each review thread's state (resolved, by whom, outdated) and anchor, joined to
//        `review-comments.json` by its root comment's `databaseId`.

import Foundation

public struct ThreadsRecord: Decodable, Sendable, Equatable {
    public struct Thread: Decodable, Sendable, Equatable {
        public struct Comments: Decodable, Sendable, Equatable {
            public struct Node: Decodable, Sendable, Equatable { public var databaseId: Int? }
            public var nodes: [Node]?
        }
        public var id: String?
        public var isResolved: Bool?
        public var isOutdated: Bool?
        public var resolvedBy: GitHubUser?
        public var path: String?
        public var line: Int?
        public var originalLine: Int?
        public var startLine: Int?
        public var originalStartLine: Int?
        public var diffSide: String?
        public var subjectType: String?
        public var comments: Comments?

        /// The root comment's id.
        public var root: Int? { comments?.nodes?.first?.databaseId }
    }

    public var items: [Thread]

    public init(from decoder: Decoder) throws { items = try [Thread](from: decoder) }
}
