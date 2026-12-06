//  WHAT: prreview's own keys, flat beside `granite-answer/1`'s: the action that ran and the keys it gives. Every key is
//        optional and left out when nil; a list an action gives is always encoded, `[]` when empty. Plural keys are
//        rows; a singular key is one unit in full.

import Foundation

public struct PRReviewFacts: Codable, Sendable, Equatable {
    /// Its keys, named by type: what each action gives is declared from these (`PRReviewAction.gives`).
    public enum CodingKeys: String, CodingKey, CaseIterable {
        case action, trail, pull, iterations, decisions, gaps, steps, files, more, focus, step, decision, file, iteration
    }

    /// The action that ran.
    public var action: String
    public var trail: PRTrail?
    public var pull: PRPull?
    public var iterations: [PRIterationLine]?
    public var decisions: [PRDecisionLine]?
    public var gaps: [PRGap]?
    public var steps: [PRStepLine]?
    /// The final diff's paths, bytewise order.
    public var files: [String]?
    public var more: PRMore?
    public var focus: PRFocus?
    public var step: PRStep?
    public var decision: PRDecision?
    public var file: PRFile?
    public var iteration: PRIteration?

    public init(action: String, trail: PRTrail? = nil, pull: PRPull? = nil, iterations: [PRIterationLine]? = nil,
                decisions: [PRDecisionLine]? = nil, gaps: [PRGap]? = nil, steps: [PRStepLine]? = nil, files: [String]? = nil,
                more: PRMore? = nil, focus: PRFocus? = nil, step: PRStep? = nil, decision: PRDecision? = nil, file: PRFile? = nil,
                iteration: PRIteration? = nil) {
        self.action = action; self.trail = trail; self.pull = pull; self.iterations = iterations; self.decisions = decisions
        self.gaps = gaps; self.steps = steps; self.files = files; self.more = more; self.focus = focus; self.step = step
        self.decision = decision; self.file = file; self.iteration = iteration
    }
}
