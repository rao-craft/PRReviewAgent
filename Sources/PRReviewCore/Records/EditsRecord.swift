//  WHAT: GraphQL `GitHistoryEdits`: each edited comment's or review's revisions (`userContentEdits`), by its node id.
//        Each edit's `diff` is read as that revision's whole text (§20, risk 1).

import Foundation

public struct EditsRecord: Decodable, Sendable, Equatable {
    public struct Edit: Decodable, Sendable, Equatable {
        public var id: String?
        public var createdAt: String?
        public var editedAt: String?
        public var deletedAt: String?
        public var editor: GitHubUser?
        public var deletedBy: GitHubUser?
        public var diff: String?
    }

    public struct Connection: Decodable, Sendable, Equatable {
        public var totalCount: Int?
        public var nodes: [Edit]?
    }

    public var byNode: [String: Connection]

    public init(from decoder: Decoder) throws { byNode = try [String: Connection](from: decoder) }
}
