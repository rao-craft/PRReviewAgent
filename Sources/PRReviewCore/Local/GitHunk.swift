//  WHAT: One hunk of a unified diff, verbatim from its `@@` line, with its old and new ranges and the lines it removes and
//        adds by number.

import Foundation

public struct GitHunk: Codable, Sendable, Equatable {
    public var oldStart: Int
    public var oldCount: Int
    public var newStart: Int
    public var newCount: Int
    /// From the `@@` line to the hunk's last line, verbatim.
    public var text: String

    public init(oldStart: Int, oldCount: Int, newStart: Int, newCount: Int, text: String) {
        self.oldStart = oldStart; self.oldCount = oldCount; self.newStart = newStart; self.newCount = newCount; self.text = text
    }

    /// One line of the hunk with its numbers.
    public struct Line: Sendable, Equatable {
        public enum Mark: Sendable, Equatable { case context, removed, added }
        public var mark: Mark
        public var text: String
        /// Its old number (context and removed lines).
        public var old: Int?
        /// Its new number (context and added lines).
        public var new: Int?
    }

    /// Every line after the `@@` line, numbered.
    public var lines: [Line] {
        var old = oldStart, new = newStart
        var out: [Line] = []
        for raw in text.split(separator: "\n", omittingEmptySubsequences: false).dropFirst() {
            guard let mark = raw.first else { continue }
            let body = String(raw.dropFirst())
            switch mark {
            case " ": out.append(Line(mark: .context, text: body, old: old, new: new)); old += 1; new += 1
            case "-": out.append(Line(mark: .removed, text: body, old: old, new: nil)); old += 1
            case "+": out.append(Line(mark: .added, text: body, old: nil, new: new)); new += 1
            default: continue
            }
        }
        return out
    }

    /// The old line numbers it removes.
    public var removed: [Int] { lines.compactMap { $0.mark == .removed ? $0.old : nil } }
    /// The new line numbers it adds.
    public var added: [Int] { lines.compactMap { $0.mark == .added ? $0.new : nil } }
    /// Its added lines' text.
    public var addedText: [String] { lines.filter { $0.mark == .added }.map(\.text) }
    /// Its removed lines' text.
    public var removedText: [String] { lines.filter { $0.mark == .removed }.map(\.text) }

    /// Whether its range on `side` holds `line`.
    public func holds(_ line: Int, on side: Side) -> Bool {
        let start = side == .new ? newStart : oldStart
        let count = side == .new ? newCount : oldCount
        return count == 0 ? line == start : (start..<(start + count)).contains(line)
    }
}
