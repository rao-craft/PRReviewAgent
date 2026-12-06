//  WHAT: GitAgent's `history` answer, narrowed to the keys prreview reads, every one optional, so a GitAgent that says
//        more still answers. Its `interactions` are never read: they are GitAgent's, and Craft shows them.

import Foundation

public struct GitHistoryView: Codable, Sendable, Equatable {
    public struct Access: Codable, Sendable, Equatable {
        public struct Tried: Codable, Sendable, Equatable {
            enum CodingKeys: String, CodingKey { case readAs = "as", user, status, skipped }
            public var readAs: String?
            public var user: String?
            public var status: Int?
            public var skipped: String?
        }
        enum CodingKeys: String, CodingKey { case read, readAs = "as", user, visibility, reason, tried }
        public var read: Bool
        public var readAs: String?
        public var user: String?
        public var visibility: String?
        public var reason: String?
        public var tried: [Tried]?
    }

    public struct Pull: Codable, Sendable, Equatable {
        public struct Head: Codable, Sendable, Equatable {
            public var ref: String?
            public var sha: String?
            public var repository: String?
        }
        public struct Base: Codable, Sendable, Equatable {
            public var ref: String?
            public var sha: String?
        }
        public struct Merged: Codable, Sendable, Equatable {
            public var sha: String?
            public var at: String?
            public var by: String?
            public var kind: String?
        }
        public struct Closed: Codable, Sendable, Equatable { public var at: String? }
        public var title: String?
        public var state: String?
        public var head: Head?
        public var base: Base?
        public var merged: Merged?
        public var closed: Closed?
    }

    public struct Store: Codable, Sendable, Equatable {
        public var path: String?
        public var head: String?
        public var base: String?
        public var seen: String?
    }

    public struct Record: Codable, Sendable, Equatable {
        public var name: String
        public var path: String
        public var source: String?
        public var count: Int?
        public var pages: Int?
        public var complete: Bool?
        public var total: Int?
        public var cap: Int?

        public init(name: String, path: String, source: String? = nil, count: Int? = nil, pages: Int? = nil, complete: Bool? = nil,
                    total: Int? = nil, cap: Int? = nil) {
            self.name = name; self.path = path; self.source = source; self.count = count; self.pages = pages; self.complete = complete
            self.total = total; self.cap = cap
        }
    }

    public struct Fetched: Codable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey { case sha, role = "as", ref }
        public var sha: String
        public var role: String?
        public var ref: String?
    }

    public struct Unfetched: Codable, Sendable, Equatable {
        enum CodingKeys: String, CodingKey { case sha, role = "as", why, said }
        public var sha: String?
        public var role: String?
        public var why: String?
        public var said: String?
    }

    public struct Unread: Codable, Sendable, Equatable {
        public var record: String
        public var why: String?
        public var sha: String?
        public var said: String?
    }

    public struct History: Codable, Sendable, Equatable {
        public var format: String?
        public var number: Int?
        public var url: String?
        public var into: String?
        public var access: Access?
        public var pull: Pull?
        public var store: Store?
        public var records: [Record]?
        public var fetched: [Fetched]?
        public var unfetched: [Unfetched]?
        public var unread: [Unread]?
    }

    public struct Signin: Codable, Sendable, Equatable {
        public var state: String?
        public var url: String?
        public var code: String?
        public var secret: String?
    }

    public var host: String?
    public var repository: String?
    public var history: History?
    public var signin: Signin?
}
