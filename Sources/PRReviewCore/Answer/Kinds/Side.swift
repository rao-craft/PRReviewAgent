//  WHAT: The side of a diff a line is on: new (GitHub's RIGHT) or old (LEFT).

import Foundation

public enum Side: String, Codable, Sendable, CaseIterable {
    case new, old
}
