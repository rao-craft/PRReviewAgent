//  WHAT: A decision before it has an id: its kind and basis, the step it opens at, who, what it is about, its outcome,
//        evidence and hunks, and what its links are found from.

import Foundation

struct DecisionDraft: Sendable {
    var kind: DecisionKind
    var basis: DecisionBasis
    var by: String?
    var step: Int
    var url: String?
    var about: PRAbout?
    var outcome: [PROutcome] = []
    var evidence: [EvidenceDraft] = []
    var hunks: [PRHunk] = []
    var steps: [Int] = []
    /// A thread's root comment id.
    var thread: Int?
    /// A request's review id.
    var review: Int?
    /// A thread's final hunk ids, once tracked to the head.
    var anchored: [Int] = []
    /// The commit shas a rewrite, drop or revert pairs.
    var pair: [String] = []

    init(kind: DecisionKind, basis: DecisionBasis, by: String?, step: Int) {
        self.kind = kind; self.basis = basis; self.by = by; self.step = step
    }
}
