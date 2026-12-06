//  WHAT: Kept trails of a given shape, made in memory from a built one: so many files, main steps and decisions, or one
//        unit given a hunk or a `said` longer than a page. The page tests cut them; nothing is built or kept.

import Foundation
import PRReviewCore

public enum SyntheticTrail {
    /// `kept` with `files` final paths, its first `steps` main step rows and its first `decisions` decision rows.
    public static func shaped(_ kept: KeptTrail, files: Int, steps: Int, decisions: Int) -> KeptTrail {
        var trail = kept
        trail.index.files = (1...max(files, 1)).prefix(files).map { String(format: "src/module%03d/reader%03d.swift", $0, $0) }
        trail.index.steps = Array(kept.index.steps.prefix(steps))
        trail.index.decisions = Array(kept.index.decisions.prefix(decisions))
        trail.index.trail.counts.files = files
        return trail
    }

    /// `count` lines of made-up code, each about 70 characters.
    public static func lines(_ count: Int) -> String {
        (1...count).map { String(format: "+    let tide%04d = reader.next(batch: %04d) // a made-up line of code to fill", $0, $0) }.joined(separator: "\n")
    }
}
