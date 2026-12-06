//  WHAT: The login `history` read as, and what it did in the pull request.

import Foundation

public struct PRViewer: Codable, Sendable, Equatable {
    public var login: String
    public var roles: [ViewerRole]

    public init(login: String, roles: [ViewerRole]) { self.login = login; self.roles = roles }
}
