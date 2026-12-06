//  WHAT: What a call reads: the whole trail, or one of its units in full. Every action looks. The table each declares
//        (the fields it reads and requires, the keys it gives) is the one the run switches on and the agent declares
//        (`PRReviewActions`): one table, no second copy.

import Foundation

public enum PRReviewAction: String, Codable, Sendable, CaseIterable {
    /// The pull request's trail: its rows, a page at a time.
    case trail
    /// One step of the trail in full.
    case step
    /// One decision of the trail in full.
    case decision
    /// One file of the final diff in full.
    case file
    /// One iteration (a pushed head) in full.
    case iteration

    /// The fields a call of it is handed; every other field is cleared before the run reads the call.
    public var reads: [PRReviewField] {
        let named: [PRReviewField] = [.url, .number, .repository, .trail]
        switch self {
        case .trail: return named + [.page]
        case .step: return named + [.step, .page]
        case .decision: return named + [.decision, .page]
        case .file: return named + [.path, .depth, .page]
        case .iteration: return named + [.iteration, .page]
        }
    }

    /// The fields a call of it must give.
    public var requires: [PRReviewField] {
        switch self {
        case .trail: return []
        case .step: return [.step]
        case .decision: return [.decision]
        case .file: return [.path]
        case .iteration: return [.iteration]
        }
    }

    /// The keys every answer of it carries, in that order.
    public var gives: [PRReviewFacts.CodingKeys] {
        switch self {
        case .trail: return [.trail, .pull, .iterations, .decisions, .gaps, .steps, .files]
        case .step: return [.trail, .step, .gaps]
        case .decision: return [.trail, .decision, .gaps]
        case .file: return [.trail, .file, .gaps]
        case .iteration: return [.trail, .iteration, .gaps]
        }
    }

    /// The keys an answer of it carries only for some calls: `more` past one page, `focus` for a link with a tail.
    public var mayGive: [PRReviewFacts.CodingKeys] { self == .trail ? [.more, .focus] : [.more] }

    /// What a call that names no action does, in any moment (and with none).
    public static func bare(in moment: PRMoment?) -> PRReviewAction { .trail }
}
