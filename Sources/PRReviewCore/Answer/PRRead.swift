//  WHAT: How GitAgent's `history` read GitHub, and as whom: its `access`, as is.

import Foundation

public struct PRRead: Codable, Sendable, Equatable {
    enum CodingKeys: String, CodingKey { case readAs = "as", user, visibility }

    public var readAs: ReadAs
    public var user: String?
    public var visibility: Visibility?

    public init(readAs: ReadAs, user: String?, visibility: Visibility?) { self.readAs = readAs; self.user = user; self.visibility = visibility }
}
