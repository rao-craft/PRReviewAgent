//  WHAT: REST `repos/O/R/pulls/N`, the fields the trail reads: its page, title, body, state, the heads and the base as
//        GitHub recorded them, the merge, the times, and GitHub's own counts.

import Foundation

public struct PullRecord: Decodable, Sendable, Equatable {
    public struct Ref: Decodable, Sendable, Equatable {
        public struct Repo: Decodable, Sendable, Equatable {
            enum CodingKeys: String, CodingKey { case fullName = "full_name", visibility, isPrivate = "private" }
            public var fullName: String?
            public var visibility: String?
            public var isPrivate: Bool?
        }
        public var ref: String?
        public var sha: String?
        public var repo: Repo?
    }

    enum CodingKeys: String, CodingKey {
        case number, title, body, state, draft, merged, user, head, base, additions, deletions, commits
        case htmlUrl = "html_url", mergeCommitSha = "merge_commit_sha", mergedBy = "merged_by", mergedAt = "merged_at"
        case closedAt = "closed_at", createdAt = "created_at", updatedAt = "updated_at", changedFiles = "changed_files"
    }

    public var number: Int?
    public var htmlUrl: String?
    public var title: String?
    public var body: String?
    public var state: String?
    public var draft: Bool?
    public var merged: Bool?
    public var mergeCommitSha: String?
    public var mergedBy: GitHubUser?
    public var mergedAt: String?
    public var closedAt: String?
    public var createdAt: String?
    public var updatedAt: String?
    public var user: GitHubUser?
    public var head: Ref?
    public var base: Ref?
    public var changedFiles: Int?
    public var additions: Int?
    public var deletions: Int?
    public var commits: Int?
}
