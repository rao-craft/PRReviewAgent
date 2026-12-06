//  WHAT: `prreview-index/1`: every trail kept, one row each, sorted by (repository, number, updated, id). A kept trail
//        is never removed.

import Foundation

public struct TrailIndex: Codable, Sendable, Equatable {
    public struct Row: Codable, Sendable, Equatable {
        public var id: String
        public var repository: String
        public var number: Int
        public var head: String
        public var updated: String
        public var state: PullState
        /// Relative to `support/trails`.
        public var file: String

        public init(id: String, repository: String, number: Int, head: String, updated: String, state: PullState, file: String) {
            self.id = id; self.repository = repository; self.number = number; self.head = head; self.updated = updated
            self.state = state; self.file = file
        }
    }

    public var format: String
    public var trails: [Row]

    public init(trails: [Row] = []) { format = "prreview-index/1"; self.trails = trails }

    /// `row` added once, the rows sorted.
    public mutating func add(_ row: Row) {
        guard !trails.contains(where: { $0.id == row.id }) else { return }
        trails.append(row)
        trails.sort { ($0.repository, $0.number, $0.updated, $0.id) < ($1.repository, $1.number, $1.updated, $1.id) }
    }
}
