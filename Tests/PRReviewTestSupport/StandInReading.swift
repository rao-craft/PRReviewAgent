//  WHAT: The tests' `git` agent for the core suites: it plays `history` from a recorded variant (or throws its
//        `.refusal.json` as GitAgent's refusal), and answers `status`, `list` and `runs` from `Tests/Fixtures/git/`.
//        It keeps every call, so a test reads what prreview asked of git, and in what order.

import Foundation
import PRReviewCore

public final class StandInReading: RepositoryReading, @unchecked Sendable {
    private let lock = NSLock()
    private var _variant: String
    private var _calls: [String] = []
    private var _asks: [HistoryAsk] = []
    private var _snapshots: [String] = []
    public let support: String
    public let fixture: FixtureRepo
    public var status = "status"
    public var pulls = "pulls"
    public var runs: [Int: String] = [9002: "run-9002"]

    public init(variant: String = "base", support: String, fixture: FixtureRepo = .shared) {
        _variant = variant
        self.support = support
        self.fixture = fixture
    }

    public var variant: String {
        get { lock.withLock { _variant } }
        set { lock.withLock { _variant = newValue } }
    }

    /// Every call, as `action` (and for `runs`, `runs <id>`).
    public var calls: [String] { lock.withLock { _calls } }
    public var asks: [HistoryAsk] { lock.withLock { _asks } }
    /// The store's snapshot as each `history` left it, before prreview read it.
    public var snapshots: [String] { lock.withLock { _snapshots } }

    func log(_ call: String) { lock.withLock { _calls.append(call) } }

    public func status() async throws -> GitStatusView {
        log("status")
        return try Self.answer(status, as: GitStatusView.self, step: "status", fixture: fixture)
    }

    public func openPulls(owner: String, name: String, branch: String) async throws -> GitPullsView {
        log("list")
        return try Self.answer(pulls, as: GitPullsView.self, step: "list", fixture: fixture)
    }

    public func history(_ ask: HistoryAsk) async throws -> GitHistoryView {
        log("history")
        lock.withLock { _asks.append(ask) }
        let refusal = FakeHistory.folder + "/\(variant).refusal.json"
        if FileManager.default.fileExists(atPath: refusal) { throw try Self.refusal(refusal, step: "history") }
        let view = try FakeHistory.serve(variant, into: ask.into, support: support, fixture: fixture)
        let store = ask.into + "/harbor/tidebook.git"
        if FileManager.default.fileExists(atPath: store) {
            let snapshot = try FakeHistory.snapshot(store, fixture: fixture)
            lock.withLock { _snapshots.append(snapshot) }
        }
        return view
    }

    public func run(owner: String, name: String, id: Int) async throws -> GitRunView {
        log("runs \(id)")
        guard let file = runs[id] else {
            throw NeedRefusal(step: "runs", kind: "call", reasons: ["No run \(id) in \(owner)/\(name)."])
        }
        return try Self.answer(file, as: GitRunView.self, step: "runs", fixture: fixture)
    }

    /// `Tests/Fixtures/git/<name>.json`, or its `.refusal.json` thrown.
    static func answer<T: Decodable>(_ name: String, as type: T.Type, step: String, fixture: FixtureRepo) throws -> T {
        let folder = FixtureRepo.fixtures + "/git/"
        if name.hasSuffix(".refusal") { throw try refusal(folder + name + ".json", step: step) }
        let text = fixture.substitute(try String(contentsOfFile: folder + name + ".json", encoding: .utf8), into: "", support: "")
        return try JSONDecoder().decode(T.self, from: Data(text.utf8))
    }

    static func refusal(_ path: String, step: String) throws -> NeedRefusal {
        struct Recorded: Decodable { var kind: String; var reasons: [String] }
        let recorded = try JSONDecoder().decode(Recorded.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        return NeedRefusal(step: step, kind: recorded.kind, reasons: recorded.reasons)
    }
}
