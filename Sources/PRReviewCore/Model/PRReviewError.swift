//  WHAT: Why a call answered nothing, in the kinds the answer standard counts, each reason one sentence with its fix.
//        `input`: the call's input cannot be read (a link that is not a pull request's). `call`: the caller corrects it
//        (another host, a unit the trail lacks, nothing kept). `device`: this Mac lacks git, or a new enough one.
//        `reach`: GitHub, or a git read, did not answer, or git needs a sign-in. `host`: the host gave no support
//        folder, or serves no `git`.

import Foundation

public struct PRReviewError: Error, Sendable, Equatable, CustomStringConvertible {
    public enum Kind: String, Sendable, Equatable, CaseIterable {
        case input, call, device, reach, host
    }

    public var kind: Kind
    public var reasons: [String]

    public init(_ kind: Kind, _ reasons: [String]) { self.kind = kind; self.reasons = reasons }
    public init(_ kind: Kind, _ reason: String) { self.init(kind, [reason]) }

    public var description: String {
        reasons.count == 1 ? reasons[0] : "\(reasons.count) problems:\n" + reasons.map { "- " + $0 }.joined(separator: "\n")
    }

    public static func call(_ reason: String) -> PRReviewError { PRReviewError(.call, reason) }
    public static func input(_ reason: String) -> PRReviewError { PRReviewError(.input, reason) }
}
