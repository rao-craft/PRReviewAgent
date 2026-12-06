//  WHAT: REST `issues/N/comments`, every page: the comments read anonymously, and counted against the timeline signed in.

import Foundation

public struct IssueCommentsRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey {
            case id, user, body
            case nodeId = "node_id", createdAt = "created_at", updatedAt = "updated_at", htmlUrl = "html_url"
        }
        public var id: Int
        public var nodeId: String?
        public var user: GitHubUser?
        public var body: String?
        public var createdAt: String?
        public var updatedAt: String?
        public var htmlUrl: String?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
