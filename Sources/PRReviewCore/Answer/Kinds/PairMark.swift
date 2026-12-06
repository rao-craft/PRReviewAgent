//  WHAT: How range-diff paired a commit across a force push: the same, changed, dropped (old only) or added (new only).

import Foundation

public enum PairMark: String, Codable, Sendable, CaseIterable {
    case same, changed, dropped, added
}
