//  WHAT: An evidence item before it is numbered in its unit.

import Foundation

struct EvidenceDraft: Sendable, Equatable {
    var step: Int?
    var by: String?
    var at: String?
    var source: PRSource
    var quote: String

    func numbered(_ id: Int) -> PREvidence {
        PREvidence(id: id, step: step, by: by, at: at, source: source, quote: TextDiff.lf(quote))
    }
}
