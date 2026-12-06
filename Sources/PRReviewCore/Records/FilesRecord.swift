//  WHAT: REST `pulls/N/files`, every page: counted against git's final diff, never read for a patch.

import Foundation

public struct FilesRecord: Decodable, Sendable, Equatable {
    public struct Item: Decodable, Sendable, Equatable {
        public var filename: String
        public var status: String?
        public var additions: Int?
        public var deletions: Int?
    }

    public var items: [Item]

    public init(from decoder: Decoder) throws { items = try [Item](from: decoder) }
}
