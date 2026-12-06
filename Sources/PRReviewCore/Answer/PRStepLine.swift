//  WHAT: One step as a row: its id, kind, who, its day from the pull request's creation, the start of what it said, and
//        what kind of verdict, how many comments or what checks it carries.

import Foundation

public struct PRStepLine: Codable, Sendable, Equatable {
    public var id: Int
    public var kind: StepKind
    public var by: String?
    public var day: Int
    /// At most 60 characters: a subject, a comment's lead, a new title.
    public var said: String?
    public var cut: Int?
    public var state: ReviewState?
    /// A review's inline comments.
    public var n: Int?
    public var checks: CheckState?
    /// The `__typename` or REST event of an `other` step.
    public var type: String?

    public init(id: Int, kind: StepKind, by: String?, day: Int, said: String?, cut: Int?, state: ReviewState?, n: Int?, checks: CheckState?,
                type: String?) {
        self.id = id; self.kind = kind; self.by = by; self.day = day; self.said = said; self.cut = cut; self.state = state; self.n = n
        self.checks = checks; self.type = type
    }
}
