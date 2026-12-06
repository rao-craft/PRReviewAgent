//  WHAT: A call's answer: `granite-answer/1`'s `paths`, always empty, beside the facts its action gives, flat in one object.

import Foundation
import GraniteAgents
import PRReviewCore

/// What a call answers: `granite-answer/1`'s `paths` (always empty: prreview writes nothing in the host's folder) and
/// beside it the trail's facts, flat in one object: the action, and the keys its action gives.
public struct PRReviewResult: AgentAnswer, Equatable {
    public var paths: [String]
    public var facts: PRReviewFacts

    public init(paths: [String] = [], facts: PRReviewFacts) { self.paths = paths; self.facts = facts }

    private enum Keys: String, CodingKey { case paths }

    public init(from decoder: Decoder) throws {
        paths = try decoder.container(keyedBy: Keys.self).decode([String].self, forKey: .paths)
        facts = try PRReviewFacts(from: decoder)
    }

    public func encode(to encoder: Encoder) throws {
        try facts.encode(to: encoder)
        var keyed = encoder.container(keyedBy: Keys.self)
        try keyed.encode(paths, forKey: .paths)
    }
}
