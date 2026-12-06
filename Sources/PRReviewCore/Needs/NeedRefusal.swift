//  WHAT: A `git` call that GitAgent refused, kept as GitAgent said it: the step it was (`history`, `status`, `list`,
//        `runs`), its refusal's kind, and its reasons. The run turns it into prreview's own refusal or a gap.

import Foundation

public struct NeedRefusal: Error, Sendable, Equatable, CustomStringConvertible {
    public var step: String
    /// GitAgent's refusal kind (`call`, `device`, `reach`, `host`, `input`, …).
    public var kind: String
    public var reasons: [String]

    public init(step: String, kind: String, reasons: [String]) { self.step = step; self.kind = kind; self.reasons = reasons }

    public var description: String { "`git` refused `\(step)` (\(kind)): " + reasons.joined(separator: " ") }
}
