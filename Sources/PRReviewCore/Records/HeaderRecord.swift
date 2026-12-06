//  WHAT: GraphQL `GitHistoryHeader`'s `pullRequest`: the body and every revision of it (`userContentEdits`), and the
//        issues it closes (`closingIssuesReferences`).

import Foundation

public struct HeaderRecord: Decodable, Sendable, Equatable {
    public struct Closing: Decodable, Sendable, Equatable {
        public struct Node: Decodable, Sendable, Equatable {
            public var number: Int
            public var title: String?
            public var body: String?
            public var url: String?
            public var state: String?
            public var repository: GitHubNameWithOwner?
        }
        public var totalCount: Int?
        public var nodes: [Node]?
    }

    public var id: String?
    public var url: String?
    public var title: String?
    public var body: String?
    public var createdAt: String?
    public var author: GitHubUser?
    public var closingIssuesReferences: Closing?
    public var userContentEdits: EditsRecord.Connection?
}
