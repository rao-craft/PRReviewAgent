//  WHAT: REST `pulls/N/commits`, every page: each commit's sha and the logins GitHub matched to its author and committer.

import Foundation

public struct CommitsRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        public var sha: String
        public var author: GitHubUser?
        public var committer: GitHubUser?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
