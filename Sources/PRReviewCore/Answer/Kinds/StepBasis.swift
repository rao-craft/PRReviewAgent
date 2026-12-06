//  WHAT: What a step's time is: the host's (an event's own time) or a commit's committed date, since GitHub keeps no
//        push time.

import Foundation

public enum StepBasis: String, Codable, Sendable, CaseIterable {
    case host, committed
}
