//  WHAT: What a hunk is to the decision that carries it. Set only inside a decision.

import Foundation

public enum HunkRole: String, Codable, Sendable, CaseIterable {
    case introduced, changed, removed, anchored, touched, interdiff, resolution
}
