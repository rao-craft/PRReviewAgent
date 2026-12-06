//  WHAT: The tests' stand-in for GitAgent's `history`: given `into` and a recorded variant, it builds the bare store the
//        way GitAgent would (init, `gc.auto 0`, each `fetched` sha fetched by id from the fixture's `origin.git`, each
//        `unfetched` one never), writes the variant's records (falling back to `base/`) with tokens substituted, and
//        answers its `answer.json`. It is the test's stand-in, never prreview's code.

import Foundation
import PRReviewCore

public enum FakeHistory {
    public static var folder: String { FixtureRepo.fixtures + "/history" }

    /// The variant's answer, substituted, as text.
    public static func answerText(_ variant: String, into: String, support: String, fixture: FixtureRepo = .shared) throws -> String {
        let text = try String(contentsOfFile: folder + "/\(variant)/answer.json", encoding: .utf8)
        return fixture.substitute(text, into: into, support: support)
    }

    /// Serves `variant` into `into`, and answers it.
    public static func serve(_ variant: String, into: String, support: String, fixture: FixtureRepo = .shared) throws -> GitHistoryView {
        let text = try answerText(variant, into: into, support: support, fixture: fixture)
        let view = try JSONDecoder().decode(GitHistoryView.self, from: Data(text.utf8))
        guard let history = view.history, history.access?.read == true else { return view }
        let store = into + "/harbor/tidebook.git"
        if !FileManager.default.fileExists(atPath: store) {
            try FileManager.default.createDirectory(atPath: store, withIntermediateDirectories: true)
            try Shell.git(["init", "--bare", "-q", store], root: fixture.root)
            try Shell.git(["config", "gc.auto", "0"], in: store, root: fixture.root)
        }
        for entry in history.fetched ?? [] {
            try Shell.git(["fetch", "-q", "--no-tags", "--no-write-fetch-head", fixture.tokens["origin"]!, "\(entry.sha):\(entry.ref ?? "refs/history/7/seen/\(entry.sha)")"],
                          in: store, root: fixture.root)
        }
        let records = into + "/harbor/tidebook/pull/7/records"
        try? FileManager.default.removeItem(atPath: records)
        try FileManager.default.createDirectory(atPath: records, withIntermediateDirectories: true)
        for record in history.records ?? [] {
            let own = folder + "/\(variant)/records/\(record.name).json"
            let source = FileManager.default.fileExists(atPath: own) ? own : folder + "/base/records/\(record.name).json"
            guard FileManager.default.fileExists(atPath: source) else { continue }
            let body = fixture.substitute(try String(contentsOfFile: source, encoding: .utf8), into: into, support: support)
            try Data(body.utf8).write(to: URL(fileURLWithPath: records + "/\(record.name).json"))
        }
        return view
    }

    /// A hash of the store's refs and objects: what a look must leave as it was.
    public static func snapshot(_ store: String, fixture: FixtureRepo = .shared) throws -> String {
        let refs = try Shell.git(["for-each-ref"], in: store, root: fixture.root)
        let objects = try Shell.git(["cat-file", "--batch-all-objects", "--batch-check"], in: store, root: fixture.root)
        let config = (try? String(contentsOfFile: store + "/config", encoding: .utf8)) ?? ""
        return Digest.sha256(refs + "\n" + objects + "\n" + config)
    }
}
