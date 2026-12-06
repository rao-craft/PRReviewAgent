//  WHAT: The rows a `trail` answer cuts its pages from: the trail, the pull request, and one row per iteration,
//        decision, gap, main step and final path.

import Foundation

public struct KeptIndex: Codable, Sendable, Equatable {
    public var trail: PRTrail
    public var pull: PRPull
    public var iterations: [PRIterationLine]
    public var decisions: [PRDecisionLine]
    public var gaps: [PRGap]
    public var steps: [PRStepLine]
    public var files: [String]

    public init(trail: PRTrail, pull: PRPull, iterations: [PRIterationLine], decisions: [PRDecisionLine], gaps: [PRGap],
                steps: [PRStepLine], files: [String]) {
        self.trail = trail; self.pull = pull; self.iterations = iterations; self.decisions = decisions; self.gaps = gaps
        self.steps = steps; self.files = files
    }
}
