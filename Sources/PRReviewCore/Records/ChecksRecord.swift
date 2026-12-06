//  WHAT: REST check runs and statuses per commit, as `history` gathered them: sha → whether GitHub had the commit, every
//        check run, and the combined status's contexts.

import Foundation

public struct ChecksRecord: Decodable, Sendable, Equatable {
    public struct Run: Decodable, Sendable, Equatable {
        public struct App: Decodable, Sendable, Equatable { public var slug: String? }
        enum CodingKeys: String, CodingKey {
            case id, name, status, conclusion, app
            case startedAt = "started_at", completedAt = "completed_at", htmlUrl = "html_url", detailsUrl = "details_url"
        }
        public var id: Int?
        public var name: String
        public var status: String?
        public var conclusion: String?
        public var startedAt: String?
        public var completedAt: String?
        public var htmlUrl: String?
        public var detailsUrl: String?
        public var app: App?
    }

    public struct Status: Decodable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey { case context, state, createdAt = "created_at", targetUrl = "target_url" }
        public var context: String
        public var state: String?
        public var createdAt: String?
        public var targetUrl: String?
    }

    public struct Combined: Decodable, Sendable, Equatable { public var statuses: [Status]? }

    public struct Entry: Decodable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey { case found, checkRuns = "check_runs", status }
        public var found: Bool?
        public var checkRuns: [Run]?
        public var status: Combined?
    }

    public var bySha: [String: Entry]

    public init(from decoder: Decoder) throws { bySha = try [String: Entry](from: decoder) }
}
