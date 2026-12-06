//  WHAT: A trail from gathered evidence, by fixed rules in a fixed order: final hunks numbered first, the steps, then
//        threads, requests, rewrites and drops, reverts, syncs, text changes, checks (with git's `runs` for a red
//        stretch's last Actions run), the end, the mentions, and the trail put together and named by its digest.

import Foundation

public struct TrailBuild: Sendable {
    public var gathered: Gathered
    public var texts: any TextDiffing
    /// N4, for one Actions run id.
    public var runs: @Sendable (Int) async -> RunRead

    public init(gathered: Gathered, texts: any TextDiffing, runs: @escaping @Sendable (Int) async -> RunRead) {
        self.gathered = gathered; self.texts = texts; self.runs = runs
    }

    public func build() async throws -> KeptTrail {
        let work = TrailWork(gathered: gathered, texts: texts, runs: runs)
        work.registerFinal()
        try await work.makeSteps()
        work.threadDecisions()
        work.requestDecisions()
        work.rewriteDecisions()
        work.revertDecisions()
        work.syncDecisions()
        work.textDecisions()
        await work.checkDecisions()
        work.endDecision()
        work.scanMentions()
        return try work.assemble()
    }
}
