//  WHAT: REST `commits/<sha>` for each head git could not serve and its parents down to the store: a commit's message,
//        parents, author and its files with their patches, or the status GitHub answered instead.

import Foundation

public struct UnservedCommitsRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        public struct Commit: Decodable, Sendable, Equatable {
            public struct Parent: Decodable, Sendable, Equatable { public var sha: String }
            public struct Inner: Decodable, Sendable, Equatable {
                public struct Person: Decodable, Sendable, Equatable {
                    public var name: String?
                    public var date: String?
                }
                public var message: String?
                public var author: Person?
                public var committer: Person?
            }
            public struct File: Decodable, Sendable, Equatable {
                enum CodingKeys: String, CodingKey { case filename, status, patch, previousFilename = "previous_filename" }
                public var filename: String
                public var previousFilename: String?
                public var status: String?
                public var patch: String?
            }
            public var parents: [Parent]?
            public var commit: Inner?
            public var files: [File]?
        }
        public var sha: String
        public var status: Int
        /// What GitHub said with a status that is not 200.
        public var message: String?
        public var commit: Commit?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
