//  WHAT: The input fields an action may read, by the names a call writes them. `directory` is the host's and is never
//        among them.

import Foundation

public enum PRReviewField: String, Codable, Sendable, CaseIterable {
    case url, number, repository, trail, step, decision, iteration, path, depth, page
}
