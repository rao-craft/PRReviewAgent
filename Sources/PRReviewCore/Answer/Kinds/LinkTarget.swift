//  WHAT: What a link's tail or fragment names: the pull request, one of its tabs, a commit, a review comment, an issue
//        comment, a review, a file's line, or something else.

import Foundation

public enum LinkTarget: String, Codable, Sendable, CaseIterable {
    case pull, files, commits, checks, commit, reviewComment = "review-comment", issueComment = "issue-comment", review
    case fileLine = "file-line", other
}
