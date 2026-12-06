//  WHAT: One file of the final diff in full: its status, its old path, the commit steps that touched it, what texts said
//        of it, each final hunk with the commits that shaped it, the threads anchored in it, the base commits that wrote
//        what it replaced and what was said of it, and the evidence those quotes are.

import Foundation

public struct PRFile: Codable, Sendable, Equatable {
    public var path: String
    public var status: FileStatus
    public var was: String?
    public var binary: Bool?
    public var steps: [Int]
    public var said: [PRSaid]?
    public var hunks: [PRFileHunk]
    public var evidence: [PREvidence]

    public init(path: String, status: FileStatus, was: String?, binary: Bool?, steps: [Int], said: [PRSaid]?, hunks: [PRFileHunk],
                evidence: [PREvidence]) {
        self.path = path; self.status = status; self.was = was; self.binary = binary; self.steps = steps; self.said = said
        self.hunks = hunks; self.evidence = evidence
    }
}
