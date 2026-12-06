//  WHAT: What each of prreview's actions is, as Granite's declaration says it: built from the action enum the run
//        switches on, the fields each reads and requires, the keys each answer gives (the answer's own `CodingKeys`),
//        and the phases it is the default in (the run's own `PRReviewAction.bare(in:)`).
//  PIN:  NO SECOND COPY (2026-12-06). Every value is read from a table the run uses; Granite holds each answer to it, so a
//        drift is refused in PRReviewActionsTests before it ships.

import GraniteAgents
import PRReviewCore

/// prreview's declared actions.
enum PRReviewActions {
    static let all: [AgentAction] = PRReviewAction.allCases.map { action in
        .looks(action.rawValue, reads: action.reads.map(\.rawValue), required: action.requires.map(\.rawValue),
               gives: action.gives.map(\.stringValue), mayGive: action.mayGive.map(\.stringValue),
               defaultIn: PRMoment.allCases.filter { PRReviewAction.bare(in: $0) == action }.compactMap { AgentPhase(rawValue: $0.rawValue) })
    }
}
