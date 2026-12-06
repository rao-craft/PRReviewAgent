//  WHAT: REST `pulls/N/reviews`, every page: the reviews read anonymously, and counted against the timeline signed in.

import Foundation

public struct ReviewsRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey {
            case id, user, state, body
            case submittedAt = "submitted_at", commitId = "commit_id", htmlUrl = "html_url"
        }
        public var id: Int
        public var user: GitHubUser?
        public var state: String?
        public var body: String?
        public var submittedAt: String?
        public var commitId: String?
        public var htmlUrl: String?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
