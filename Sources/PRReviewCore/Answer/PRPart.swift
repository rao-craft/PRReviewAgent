//  WHAT: Which part of a split text a page carries, of how many.

import Foundation

public struct PRPart: Codable, Sendable, Equatable {
    public var part: Int
    public var of: Int

    public init(part: Int, of: Int) { self.part = part; self.of = of }
}
