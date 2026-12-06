//  WHAT: How long a git read may take before it is ended and refused as `reach`, naming the command and the step.
//        Injectable, so a test ends a read that never answers in a second.

import Foundation

public struct PRReviewLimits: Sendable, Equatable {
    /// Seconds for each git read.
    public var git: Double

    public init(git: Double = 120) { self.git = git }
}
