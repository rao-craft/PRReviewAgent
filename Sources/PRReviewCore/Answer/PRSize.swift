//  WHAT: The pull request's size, from git: the head iteration's commits, and the final diff's files and lines.

import Foundation

public struct PRSize: Codable, Sendable, Equatable {
    public var commits: Int
    public var files: Int
    public var additions: Int
    public var deletions: Int

    public init(commits: Int, files: Int, additions: Int, deletions: Int) {
        self.commits = commits; self.files = files; self.additions = additions; self.deletions = deletions
    }
}
