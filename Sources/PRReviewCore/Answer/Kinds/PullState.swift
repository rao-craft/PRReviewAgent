//  WHAT: Where the pull request stands: open, closed without merge, or merged.

import Foundation

public enum PullState: String, Codable, Sendable, CaseIterable {
    case open, closed, merged
}
