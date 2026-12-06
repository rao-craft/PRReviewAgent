//  WHAT: The core's refusals said as Granite's answer standard counts them, kind for kind.

import Foundation
import GraniteAgents
import PRReviewCore

/// prreview's refusals as the answer standard counts them, kind for kind: `input` (a link that is not a pull
/// request's), `call` (the model's to correct), `device` (git on this Mac), `reach` (GitHub, a git read, or a sign-in
/// git asks the person for) and `host` (no support folder).
extension PRReviewError: AgentRefusing {
    public var refusal: AgentRefusal {
        switch kind {
        case .input: return AgentRefusal(.input, reasons)
        case .call: return AgentRefusal(.call, reasons)
        case .device: return AgentRefusal(.device, reasons)
        case .reach: return AgentRefusal(.reach, reasons)
        case .host: return AgentRefusal(.host, reasons)
        }
    }
}
