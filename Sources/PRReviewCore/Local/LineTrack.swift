//  WHAT: A line range carried forward through a diff's hunks: whether a hunk removed a line of it (`touched`, citing the
//        hunk), and where it lands on the new side. Lines outside a hunk shift by the hunks before them; a range a hunk
//        replaced lands on the lines that replaced it.
//  PIN:  APPROXIMATE, AND SAID SO (§20, risk 6). One diff per force push and per merge; a decision says its basis.

import Foundation

public enum LineTrack {
    public struct Carried: Sendable, Equatable {
        /// The index of the first hunk whose removed lines meet the range.
        public var touched: Int?
        public var line: Int
        public var end: Int
    }

    /// `[line, end]` on the old side of `hunks`, carried to the new side.
    public static func carry(line: Int, end: Int, through hunks: [GitHunk]) -> Carried {
        let sorted = hunks.enumerated().sorted { $0.element.oldStart < $1.element.oldStart }
        var touched: Int?
        var landed: [Int] = []
        var replacing: [Int] = []
        for old in line...max(line, end) {
            var delta = 0
            var placed: Int?
            var inside = false
            for (index, hunk) in sorted {
                let first = hunk.oldCount == 0 ? hunk.oldStart + 1 : hunk.oldStart
                let last = hunk.oldStart + hunk.oldCount - 1
                if hunk.oldCount > 0, (first...last).contains(old) {
                    inside = true
                    let lines = hunk.lines
                    if let match = lines.first(where: { $0.old == old }) {
                        if match.mark == .removed {
                            if touched == nil { touched = index }
                            replacing += hunk.added
                            if hunk.added.isEmpty { replacing.append(max(1, hunk.newStart)) }
                        } else {
                            placed = match.new
                        }
                    }
                    break
                }
                if hunk.oldCount == 0 ? hunk.oldStart < old : last < old { delta += hunk.newCount - hunk.oldCount }
            }
            if !inside { placed = old + delta }
            if let placed { landed.append(placed) }
        }
        let all = landed + replacing
        let low = all.min() ?? line
        let high = all.max() ?? end
        return Carried(touched: touched, line: low, end: high)
    }
}
