//  WHAT: What a link's path after `/pull/<N>` names: one of the pull request's tabs, a commit (`/commits/<sha>`,
//        `/files/<sha>`, the second of `/files/<a>..<b>`), or something else.

import Foundation

public enum LinkTail: Sendable, Equatable {
    case files, commits, checks
    /// A commit, by a prefix of 7 to 40 hex.
    case commit(String)
    case other

    public init(_ tail: String) {
        let parts = tail.split(separator: "/").map(String.init)
        switch (parts.first, parts.count) {
        case ("files", 1): self = .files
        case ("commits", 1): self = .commits
        case ("checks", 1): self = .checks
        case ("commits", 2) where Self.hex(parts[1]): self = .commit(parts[1].lowercased())
        case ("files", 2):
            let ends = parts[1].components(separatedBy: "..")
            if let last = ends.last, ends.count <= 2, ends.allSatisfy(Self.hex) { self = .commit(last.lowercased()) } else { self = .other }
        default: self = .other
        }
    }

    /// 7 to 40 hex.
    static func hex(_ text: String) -> Bool { text.range(of: #"^[0-9a-fA-F]{7,40}$"#, options: .regularExpression) != nil }

    public var target: LinkTarget {
        switch self {
        case .files: return .files
        case .commits: return .commits
        case .checks: return .checks
        case .commit: return .commit
        case .other: return .other
        }
    }
}
