//  WHAT: What the login `history` read as did in the pull request.

import Foundation

public enum ViewerRole: String, Codable, Sendable, CaseIterable {
    case author, reviewer, commenter, requested, assignee, merger
}
