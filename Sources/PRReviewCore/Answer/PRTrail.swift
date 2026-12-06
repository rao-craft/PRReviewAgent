//  WHAT: Which kept trail an answer is cut from: its id (the head and a digest of its content), the pull request, its
//        head, GitHub's `updated_at`, and the counts over the whole trail.

import Foundation

public struct PRTrail: Codable, Sendable, Equatable {
    /// `owner/name#N@<head7>.<digest6>`: what a follow-up passes as `trail`.
    public var id: String
    public var repository: String
    public var number: Int
    public var head: String
    public var updated: String
    public var counts: PRCounts

    public init(id: String, repository: String, number: Int, head: String, updated: String, counts: PRCounts) {
        self.id = id; self.repository = repository; self.number = number; self.head = head; self.updated = updated; self.counts = counts
    }
}
