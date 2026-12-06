//  WHAT: A GitHub repository's `owner/name`, held to the patterns GitHub keeps (§11.1): an owner of letters, digits and
//        dashes, a name of letters, digits, `.`, `_` and `-` that is never `.` or `..`, a trailing `.git` dropped.

import Foundation

public struct RepoName: Sendable, Equatable, Hashable, Codable, CustomStringConvertible {
    public var owner: String
    public var name: String

    public init(owner: String, name: String) { self.owner = owner; self.name = name }

    /// `owner/name` as written.
    public var description: String { "\(owner)/\(name)" }

    /// The owner's pattern: a letter or digit, then up to 38 letters, digits or dashes.
    public static func isOwner(_ text: String) -> Bool {
        text.range(of: #"^[A-Za-z0-9][A-Za-z0-9-]{0,38}$"#, options: .regularExpression) != nil
    }

    /// The name's pattern, after a trailing `.git` is dropped.
    public static func isName(_ text: String) -> Bool {
        text != "." && text != ".." && text.range(of: #"^[A-Za-z0-9._-]{1,100}$"#, options: .regularExpression) != nil
    }

    /// `text` without a trailing `.git`.
    public static func dropGit(_ text: String) -> String {
        text.hasSuffix(".git") && text.count > 4 ? String(text.dropLast(4)) : text
    }

    /// `owner/name`, or nil when either part breaks its pattern.
    public static func parse(_ text: String) -> RepoName? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 2 else { return nil }
        let name = dropGit(parts[1])
        guard isOwner(parts[0]), isName(name) else { return nil }
        return RepoName(owner: parts[0], name: name)
    }

    /// Whether `other` names the same repository, as GitHub compares them: without case.
    public func same(as other: RepoName) -> Bool {
        owner.lowercased() == other.owner.lowercased() && name.lowercased() == other.name.lowercased()
    }
}
