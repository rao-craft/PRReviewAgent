//  WHAT: GitAgent's `runs` answer for one run, narrowed to its workflow, how it ended, its jobs and failed steps, and the
//        end of its log.

import Foundation

public struct GitRunView: Codable, Sendable, Equatable {
    public struct Run: Codable, Sendable, Equatable {
        public struct Job: Codable, Sendable, Equatable {
            public var name: String
            public var conclusion: String?
            public var failedSteps: [String]?
        }
        public var id: Int
        public var workflow: String?
        public var status: String?
        public var conclusion: String?
        public var url: String?
        public var jobs: [Job]?
    }
    public var run: Run?
    public var log: String?
}
