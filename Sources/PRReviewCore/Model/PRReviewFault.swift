//  WHAT: Something that should not happen, said as it is, never as a refusal: git answered something unreadable,
//        GitAgent's `history` answered a manifest that breaks its own rules, a record it lists is missing or not JSON,
//        or its answer does not decode.

import Foundation

public struct PRReviewFault: Error, Sendable, Equatable, CustomStringConvertible {
    public var description: String

    public init(_ description: String) { self.description = description }
}
