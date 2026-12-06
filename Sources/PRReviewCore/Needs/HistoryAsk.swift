//  WHAT: What a `history` call names: the pull request (its owner and name, or a number alone for the folder's remote)
//        and the folder to fetch and write into. No link and no token: prreview passes the parts its own `PullLink` read.

import Foundation

public struct HistoryAsk: Sendable, Equatable {
    public var owner: String?
    public var name: String?
    public var number: Int
    /// `<support>/github`.
    public var into: String

    public init(owner: String? = nil, name: String? = nil, number: Int, into: String) {
        self.owner = owner; self.name = name; self.number = number; self.into = into
    }
}
