//  WHAT: The record a piece of evidence was read from.

import Foundation

public enum SourceKind: String, Codable, Sendable, CaseIterable {
    case commit, review, threadComment = "thread-comment", issueComment = "issue-comment", body, title, edit, event, check
    case status, run, git, issue
}
