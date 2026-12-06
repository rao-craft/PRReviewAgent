//  WHAT: How a text named a piece of the change: a path, a line link, a commit sha, a backticked symbol, or a verbatim
//        quote. Each match is literal.

import Foundation

public enum MentionKind: String, Codable, Sendable, CaseIterable {
    case path, line, commit, symbol, quote
}
