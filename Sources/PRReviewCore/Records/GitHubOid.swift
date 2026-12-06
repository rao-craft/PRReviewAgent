//  WHAT: A commit named by its oid, as GraphQL nests one.

import Foundation

public struct GitHubOid: Decodable, Sendable, Equatable {
    public var oid: String?
    public var committedDate: String?
}
