//  WHAT: A step before it has an id: what it was, when, by whom, its source and words, and what the rules key on (its
//        review, comment, force push or body revision, and the files it changed).

import Foundation

struct StepDraft: Sendable {
    var kind: StepKind
    var at: String
    var basis: StepBasis = .host
    var by: String?
    var author: String?
    var iteration: Int = 1
    var source: PRSource
    var said: String?
    var was: String?
    var state: ReviewState?
    var commit: String?
    var parents: [String]?
    var checks: [PRCheck]?
    var edits: [PREdit]?
    var closes: [PRClosed]?
    var type: String?
    var review: Int?
    var comment: Int?
    /// 1-based force push index.
    var push: Int?
    var revision: Int?
    var files: [GitFile] = []
    var hunkKind: HunkKind = .change
    /// The account is gone (GitHub gave no author).
    var ghost = false

    init(kind: StepKind, at: String, source: PRSource) { self.kind = kind; self.at = at; self.source = source }

    var date: Date { Dates.instant(at) }
}
