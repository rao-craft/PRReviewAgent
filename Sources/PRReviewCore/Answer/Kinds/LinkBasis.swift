//  WHAT: Why two decisions are linked: their anchors or hunks overlap on one path, they name one step, or a request and
//        the threads of its review.

import Foundation

public enum LinkBasis: String, Codable, Sendable, CaseIterable {
    case sameLines = "same-lines", sameCommit = "same-commit", sameThread = "same-thread"
}
