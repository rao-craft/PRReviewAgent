//  WHAT: G11: the unified hunks between two revisions of a text (a body, a comment), made by git over two scratch files:
//        `git diff --no-index -U2 --no-color --no-ext-diff a b`, kept from the first `@@`. Exit 1 means they differ.
//        Nothing is written in the store.

import Foundation

public struct TextDiff: Sendable {
    public let git: GitReader
    /// `<support>/scratch/text`.
    public let folder: String

    public init(git: GitReader, folder: String) { self.git = git; self.folder = folder }

    /// The hunks from `before` to `after`; "" when they are the same.
    public func diff(_ before: String, _ after: String) async throws -> String {
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let a = folder + "/a", b = folder + "/b"
        try Data(Self.lf(before).utf8).write(to: URL(fileURLWithPath: a))
        try Data(Self.lf(after).utf8).write(to: URL(fileURLWithPath: b))
        let arguments = ["diff", "--no-index", "-U2", "--no-color", "--no-ext-diff", a, b]
        let result = try await git.result(arguments, step: "text", inStore: false)
        guard result.status == 0 || result.status == 1 else {
            throw PRReviewFault("\(GitReader.typed(arguments)) (text) exited \(result.status): \(result.tail())")
        }
        guard let start = result.out.range(of: "@@") else { return "" }
        return String(result.out[start.lowerBound...]).trimmingCharacters(in: .newlines)
    }

    /// CRLF read as LF, as every quote is.
    public static func lf(_ text: String) -> String { text.replacingOccurrences(of: "\r\n", with: "\n") }
}
