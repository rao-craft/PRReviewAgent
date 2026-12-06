//  WHAT: A login, as GitHub nests one (`{"login": "dev-one"}`).

import Foundation

public struct GitHubUser: Decodable, Sendable, Equatable {
    public var login: String?
}
