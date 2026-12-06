//  WHAT: Another decision this one is linked to, and why.

import Foundation

public struct PRLink: Codable, Sendable, Equatable {
    public var decision: Int
    public var basis: LinkBasis

    public init(decision: Int, basis: LinkBasis) { self.decision = decision; self.basis = basis }
}
