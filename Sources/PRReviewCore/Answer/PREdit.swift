//  WHAT: One edit of a text: when, by whom, whether its content was deleted, and the unified hunks between the revision
//        before it and its own.

import Foundation

public struct PREdit: Codable, Sendable, Equatable {
    public var at: String
    public var by: String?
    public var deleted: Bool?
    public var diff: String

    public init(at: String, by: String?, deleted: Bool?, diff: String) { self.at = at; self.by = by; self.deleted = deleted; self.diff = diff }
}
