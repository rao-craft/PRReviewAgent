//  WHAT: One commit of an iteration: its step, sha (7 hex) and subject.

import Foundation

public struct PRCommitLine: Codable, Sendable, Equatable {
    public var step: Int
    public var commit: String
    public var said: String

    public init(step: Int, commit: String, said: String) { self.step = step; self.commit = commit; self.said = said }
}
