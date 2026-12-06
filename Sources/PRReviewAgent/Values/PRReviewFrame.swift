//  WHAT: What a run streams to Granite: its one answer.

import Foundation

/// What a run says as it goes: its answer. Progress reaches the host as notes (`host.note`).
public enum PRReviewFrame: Sendable {
    case answered(PRReviewResult)

    public var result: PRReviewResult? {
        if case .answered(let result) = self { return result }
        return nil
    }
}
