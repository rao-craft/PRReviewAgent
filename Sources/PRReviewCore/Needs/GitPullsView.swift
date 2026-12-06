//  WHAT: GitAgent's `list` of pulls, narrowed to each pull request's number, title, branches and page.

import Foundation

public struct GitPullsView: Codable, Sendable, Equatable {
    public struct Pull: Codable, Sendable, Equatable {
        public var number: Int
        public var title: String
        public var head: String?
        public var base: String?
        public var url: String?
    }
    public var pulls: [Pull]?
}
