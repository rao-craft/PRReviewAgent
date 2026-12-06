//  WHAT: One unit of a kept trail, stored whole as it is served (hunks inlined), with the gaps that name it.

import Foundation

public struct KeptUnit<Value: Codable & Sendable & Equatable>: Codable, Sendable, Equatable {
    public var value: Value
    public var gaps: [PRGap]

    public init(value: Value, gaps: [PRGap]) { self.value = value; self.gaps = gaps }
}
