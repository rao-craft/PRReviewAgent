//  WHAT: One test's prreview: a fresh support folder, the tripwire's PATH, a logging runner, and the stand-in `git`
//        agent playing a recorded variant. A call goes through `PRReviewRun` exactly as the agent makes it.

import Foundation
import PRReviewCore

public final class Bench: @unchecked Sendable {
    public let fixture: FixtureRepo
    public let support: String
    public let tripwire: Tripwire
    public let log = LoggingRunner.Log()
    public let reading: StandInReading
    public var limits = PRReviewLimits()

    public init(variant: String = "base") throws {
        fixture = .shared
        support = try FixtureRepo.temporary("support")
        tripwire = try Tripwire()
        reading = StandInReading(variant: variant, support: support)
    }

    /// Folders put before the tripwire's on the PATH: a test's own `git`, one that never answers.
    public var before: [String] = []

    /// The environment prreview's runner is given.
    public var environment: [String: String] {
        var environment = tripwire.environment
        if !before.isEmpty { environment["PATH"] = (before + [environment["PATH"] ?? ""]).joined(separator: ":") }
        return environment
    }

    public var runner: LoggingRunner { LoggingRunner(environment: environment, log: log) }

    public var run: PRReviewRun { PRReviewRun(runner: runner, reading: reading, limits: limits) }

    public func call(_ request: PRReviewRequest) async throws -> PRReviewFacts {
        var request = request
        if request.support == nil { request.support = support }
        if request.directory == nil { request.directory = fixture.work }
        return try await run.run(request)
    }

    /// `url` with the fixture's link prefix.
    public static let pull = "https://github.com/harbor/tidebook/pull/7"

    /// The kept trail of the last build.
    public func kept() throws -> KeptTrail {
        let store = TrailStore(support: support)
        let rows = try store.index().trails
        guard let row = rows.max(by: { ($0.updated, $0.id) < ($1.updated, $1.id) }) else { throw ShellError(said: "no trail is kept") }
        return try store.trail(file: row.file)
    }

    public var store: String { support + "/github/harbor/tidebook.git" }
}
