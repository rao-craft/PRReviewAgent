//  WHAT: `prreview-trail/1`: one built trail, kept whole: its index rows, every unit as it is served with the gaps that
//        name it, and the anchors a link resolves against. Every follow-up reads it, and nothing else.

import Foundation

public struct KeptTrail: Codable, Sendable, Equatable {
    public var format: String
    public var id: String
    public var repository: String
    public var number: Int
    public var head: String
    /// `B0`.
    public var base: String
    public var mergeBase: String?
    public var updated: String
    public var state: PullState
    public var index: KeptIndex
    public var steps: [KeptUnit<PRStep>]
    public var decisions: [KeptUnit<PRDecision>]
    public var files: [KeptUnit<PRFile>]
    public var iterations: [KeptUnit<PRIteration>]
    public var anchors: KeptAnchors

    public init(id: String, repository: String, number: Int, head: String, base: String, mergeBase: String?, updated: String,
                state: PullState, index: KeptIndex, steps: [KeptUnit<PRStep>], decisions: [KeptUnit<PRDecision>],
                files: [KeptUnit<PRFile>], iterations: [KeptUnit<PRIteration>], anchors: KeptAnchors) {
        format = "prreview-trail/1"
        self.id = id; self.repository = repository; self.number = number; self.head = head; self.base = base
        self.mergeBase = mergeBase; self.updated = updated; self.state = state; self.index = index; self.steps = steps
        self.decisions = decisions; self.files = files; self.iterations = iterations; self.anchors = anchors
    }

    /// The first 6 hex of sha256 over the canonical JSON with `id` and `index.trail.id` set to `""`.
    public var digest: String {
        var blank = self
        blank.id = ""
        blank.index.trail.id = ""
        return String(Digest.sha256(CanonicalJSON.data(blank)).prefix(6))
    }

    /// `O/R#N@<head7>.<digest6>`, set on both `id` and `index.trail.id`.
    public mutating func name() {
        let id = "\(repository)#\(number)@\(head.prefix(7)).\(digest)"
        self.id = id
        index.trail.id = id
    }
}
