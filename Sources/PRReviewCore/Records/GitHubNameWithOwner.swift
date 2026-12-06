//  WHAT: A repository named by `nameWithOwner`, as GraphQL nests one.

import Foundation

public struct GitHubNameWithOwner: Decodable, Sendable, Equatable {
    public var nameWithOwner: String?
}
