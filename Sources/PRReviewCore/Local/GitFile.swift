//  WHAT: One file of a diff: its path and old path, what the diff did to it, whether it is binary, and its hunks.

import Foundation

public struct GitFile: Codable, Sendable, Equatable {
    public var path: String
    public var was: String?
    public var status: FileStatus
    public var binary: Bool
    public var hunks: [GitHunk]
    /// `remerge-diff`'s own line about it (`remerge CONFLICT (content): …`), when it says one.
    public var remerge: String?

    public init(path: String, was: String? = nil, status: FileStatus, binary: Bool = false, hunks: [GitHunk] = [], remerge: String? = nil) {
        self.path = path; self.was = was; self.status = status; self.binary = binary; self.hunks = hunks; self.remerge = remerge
    }

    /// The path its old side had.
    public var oldPath: String { was ?? path }
}
