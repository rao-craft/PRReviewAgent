//  WHAT: What a link's `#…` names: a review comment (`#discussion_r<id>`), an issue comment (`#issuecomment-<id>`), a
//        review (`#pullrequestreview-<id>`), a file and line (`#diff-<sha256 or md5 of the path>`, then `R<n>` or
//        `L<n>`, then `-R<m>` or `-L<m>`), or something else.

import Foundation

public enum LinkFragment: Sendable, Equatable {
    case reviewComment(Int)
    case issueComment(Int)
    case review(Int)
    /// The path's hash (64 or 32 hex), the side and line, and the range's end.
    case fileLine(hash: String, side: Side?, line: Int?, end: Int?)
    case other

    public init(_ fragment: String) {
        if let id = Self.id(fragment, after: "discussion_r") { self = .reviewComment(id); return }
        if let id = Self.id(fragment, after: "issuecomment-") { self = .issueComment(id); return }
        if let id = Self.id(fragment, after: "pullrequestreview-") { self = .review(id); return }
        let pattern = #"^diff-([0-9a-fA-F]{64}|[0-9a-fA-F]{32})(?:([RL])([0-9]+)(?:-([RL])([0-9]+))?)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: fragment, range: NSRange(fragment.startIndex..., in: fragment)) else {
            self = .other
            return
        }
        func group(_ index: Int) -> String? {
            guard let range = Range(match.range(at: index), in: fragment) else { return nil }
            return String(fragment[range])
        }
        let side = group(2).map { $0 == "R" ? Side.new : Side.old }
        self = .fileLine(hash: (group(1) ?? "").lowercased(), side: side, line: group(3).flatMap { Int($0) }, end: group(5).flatMap { Int($0) })
    }

    static func id(_ fragment: String, after prefix: String) -> Int? {
        guard fragment.hasPrefix(prefix) else { return nil }
        let digits = fragment.dropFirst(prefix.count)
        guard !digits.isEmpty, digits.allSatisfy(\.isNumber) else { return nil }
        return Int(digits)
    }

    public var target: LinkTarget {
        switch self {
        case .reviewComment: return .reviewComment
        case .issueComment: return .issueComment
        case .review: return .review
        case .fileLine: return .fileLine
        case .other: return .other
        }
    }
}
