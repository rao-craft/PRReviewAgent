//  WHAT: Which page an answer is, of how many.

import Foundation

public struct PRMore: Codable, Sendable, Equatable {
    public var page: Int
    public var of: Int

    public init(page: Int, of: Int) { self.page = page; self.of = of }
}
