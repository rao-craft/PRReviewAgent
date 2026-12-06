//  WHAT: Why the pull request closes an issue: a closing keyword in its text, or a link made by hand (a connected step
//        no later disconnect undid).

import Foundation

public enum CloseBasis: String, Codable, Sendable, CaseIterable {
    case keyword, linked
}
