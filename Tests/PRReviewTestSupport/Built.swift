//  WHAT: Builds shared across a test process: each recorded variant built once through `PRReviewRun` (its bench, its
//        first page, the commands it ran), so the suites that read a trail do not each run git's whole layer again.

import Foundation
import PRReviewCore

public actor Built {
    public static let shared = Built()

    public struct Build: Sendable {
        public let bench: Bench
        public let page: PRReviewFacts
        public let trail: KeptTrail
        /// The command lines the build ran.
        public let lines: [String]
    }

    private var builds: [String: Build] = [:]

    /// `variant` built once, by its link (`url`, with any tail or fragment).
    public func build(_ variant: String = "base", url: String = Bench.pull) async throws -> Build {
        let key = variant + " " + url
        if let build = builds[key] { return build }
        let bench = try Bench(variant: variant)
        let page = try await bench.call(PRReviewRequest(url: url))
        let build = Build(bench: bench, page: page, trail: try bench.kept(), lines: bench.log.lines)
        bench.log.clear()
        builds[key] = build
        return build
    }
}
