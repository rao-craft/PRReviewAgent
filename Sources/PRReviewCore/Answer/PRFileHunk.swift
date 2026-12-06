//  WHAT: One final hunk of a file with what stands behind it: the PR commits that shaped it (step ids), the threads
//        anchored in it, the base commits that wrote what it replaced, what texts said of it, and, on request, the
//        earlier history of the lines it replaced.

import Foundation

public struct PRFileHunk: Codable, Sendable, Equatable {
    public var hunk: PRHunk
    public var shapedBy: [Int]
    public var decisions: [Int]
    public var base: [PRBaseCommit]
    public var said: [PRSaid]
    public var history: [PRBaseCommit]?

    public init(hunk: PRHunk, shapedBy: [Int], decisions: [Int], base: [PRBaseCommit], said: [PRSaid], history: [PRBaseCommit]? = nil) {
        self.hunk = hunk; self.shapedBy = shapedBy; self.decisions = decisions; self.base = base; self.said = said; self.history = history
    }
}
