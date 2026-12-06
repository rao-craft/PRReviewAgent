//  WHAT: Where a hunk came from: a commit's change, GitHub's anchored `diff_hunk`, range-diff's interdiff, a merge's
//        resolution, the final diff, or REST's patch of a commit git could not serve.

import Foundation

public enum HunkKind: String, Codable, Sendable, CaseIterable {
    case change, anchored, interdiff, resolution, final, rest
}
