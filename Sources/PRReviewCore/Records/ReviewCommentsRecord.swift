//  WHAT: REST `pulls/N/comments`, every page: each review comment with its anchor (path, lines, side, the commit it was
//        made on and the one GitHub tracks it to now), GitHub's `diff_hunk`, its review, and the root a reply answers.

import Foundation

public struct ReviewCommentsRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey {
            case id, user, body, path, line, side, position
            case nodeId = "node_id", reviewId = "pull_request_review_id", replyTo = "in_reply_to_id", createdAt = "created_at"
            case updatedAt = "updated_at", htmlUrl = "html_url", diffHunk = "diff_hunk", commitId = "commit_id"
            case originalCommitId = "original_commit_id", originalLine = "original_line", startLine = "start_line"
            case originalStartLine = "original_start_line"
        }
        public var id: Int
        public var nodeId: String?
        public var reviewId: Int?
        public var replyTo: Int?
        public var user: GitHubUser?
        public var body: String?
        public var createdAt: String?
        public var updatedAt: String?
        public var htmlUrl: String?
        public var path: String?
        public var diffHunk: String?
        public var commitId: String?
        public var originalCommitId: String?
        public var line: Int?
        public var originalLine: Int?
        public var startLine: Int?
        public var originalStartLine: Int?
        public var side: String?
        public var position: Int?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
