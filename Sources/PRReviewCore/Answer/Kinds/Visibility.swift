//  WHAT: Who can see the repository, as GitHub says it.

import Foundation

public enum Visibility: String, Codable, Sendable, CaseIterable {
    case `public`, `private`, `internal`
}
