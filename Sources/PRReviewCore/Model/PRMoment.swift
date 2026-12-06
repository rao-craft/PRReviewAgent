//  WHAT: The phase of the host's work a call is made in, as Granite names the four. Read only to choose the bare action,
//        which is `trail` in every one.

import Foundation

public enum PRMoment: String, Codable, Sendable, CaseIterable {
    case sourcing, strategizing, craft, test
}
