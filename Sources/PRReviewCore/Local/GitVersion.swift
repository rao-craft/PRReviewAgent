//  WHAT: The git on this Mac, as `git version` says it, and whether it is new enough: range-diff, remerge-diff and blame
//        over a range need 2.39.

import Foundation

public struct GitVersion: Sendable, Equatable, Comparable, CustomStringConvertible {
    public var major: Int
    public var minor: Int
    public var patch: Int

    public init(major: Int, minor: Int, patch: Int) { self.major = major; self.minor = minor; self.patch = patch }

    /// `git version 2.54.0 (Apple Git-157)` read; nil when it says no version.
    public init?(said: String) {
        guard let range = said.range(of: #"git version ([0-9]+)\.([0-9]+)(?:\.([0-9]+))?"#, options: .regularExpression) else { return nil }
        let numbers = said[range].dropFirst("git version ".count).split(separator: ".").compactMap { Int($0.prefix { $0.isNumber }) }
        guard numbers.count >= 2 else { return nil }
        self.init(major: numbers[0], minor: numbers[1], patch: numbers.count > 2 ? numbers[2] : 0)
    }

    /// The oldest git prreview reads with.
    public static let floor = GitVersion(major: 2, minor: 39, patch: 0)

    public var description: String { "\(major).\(minor).\(patch)" }

    public static func < (a: GitVersion, b: GitVersion) -> Bool { (a.major, a.minor, a.patch) < (b.major, b.minor, b.patch) }
}
