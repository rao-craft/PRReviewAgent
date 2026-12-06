//  WHAT: How the pull request ended: merged with a merge commit, squashed, rebased, merged by a method GitAgent could not
//        tell, or closed without merge.

import Foundation

public enum EndHow: String, Codable, Sendable, CaseIterable {
    case merged, squashed, rebased, unknown, closed
}
