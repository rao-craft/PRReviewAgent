//  WHAT: G12's `git log --format=%x1e%H%x00%an%x00%aI%x00%s -L a,b:<path> -n <depth> M` read: only the header line after
//        each `\x1e`, never the diff, so no `-s` is needed on any version.

import Foundation

public enum BaseHistory {
    public struct Entry: Codable, Sendable, Equatable {
        public var commit: String
        public var author: String
        public var at: String
        public var subject: String
    }

    public static let format = "--format=%x1e%H%x00%an%x00%aI%x00%s"

    public static func parse(_ output: String) -> [Entry] {
        output.components(separatedBy: "\u{1e}").compactMap { chunk in
            guard let header = chunk.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first else { return nil }
            let fields = header.components(separatedBy: "\u{0}")
            guard fields.count >= 4, fields[0].count == 40 else { return nil }
            return Entry(commit: fields[0], author: fields[1], at: fields[2], subject: fields[3...].joined(separator: "\u{0}"))
        }
    }
}
