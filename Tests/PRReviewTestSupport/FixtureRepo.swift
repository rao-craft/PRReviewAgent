//  WHAT: The fixture repository the tests build: `origin.git` (bare, standing in for GitHub's side, serving a replaced
//        commit by sha), `work/tidebook` (the person's checkout), and the made-up story of `harbor/tidebook` #7: a draft
//        whose first head GitHub never kept, a fixup, a force push rebased onto a new main with a squashed pair, a
//        revert, a README conflict resolved by hand in a merge of main, a last commit, and a squash merge. Built once
//        per test process; its shas are the same on every Mac.

import Foundation

public final class FixtureRepo: @unchecked Sendable {
    public let root: String
    /// Name → sha40, and `origin` → its file url.
    public let tokens: [String: String]

    public var origin: String { root + "/origin.git" }
    public var work: String { root + "/work/tidebook" }

    init(root: String, tokens: [String: String]) { self.root = root; self.tokens = tokens }

    /// The one fixture of this test process.
    public static let shared: FixtureRepo = {
        do { return try make() } catch { fatalError("the fixture repository could not be built: \(error)") }
    }()

    /// The repository checkout this test support lives in.
    public static var repositoryRoot: String {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().path
    }

    public static var fixtures: String { repositoryRoot + "/Tests/Fixtures" }

    /// A new temp folder, resolved.
    public static func temporary(_ name: String) throws -> String {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("prreview-\(name)-\(UUID().uuidString.prefix(8))").path
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
        return URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }

    static func make() throws -> FixtureRepo {
        let root = try temporary("fixture")
        FileManager.default.createFile(atPath: root + "/gitconfig", contents: Data())
        func git(_ arguments: [String], in directory: String? = nil, date: String? = nil, check: Bool = true) throws -> String {
            try Shell.git(arguments, in: directory, root: root, date: date, check: check)
        }
        func write(_ base: String, _ path: String, _ lines: [String]) throws {
            let file = base + "/" + path
            try FileManager.default.createDirectory(atPath: (file as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: URL(fileURLWithPath: file))
        }
        func commit(_ base: String, _ message: String, _ date: String) throws -> String {
            try git(["add", "-A"], in: base)
            try git(["commit", "-q", "-m", message], in: base, date: date)
            return try git(["rev-parse", "HEAD"], in: base)
        }
        var t: [String: String] = [:]
        let origin = root + "/origin.git", work = root + "/work/tidebook", seed = root + "/seed"
        try git(["init", "--bare", "-q", origin])
        try git(["config", "uploadpack.allowAnySHA1InWant", "true"], in: origin)
        try FileManager.default.createDirectory(atPath: seed, withIntermediateDirectories: true)
        try git(["init", "-q", seed])
        try write(seed, "src/reader.swift", Story.reader)
        try write(seed, "src/entries.swift", Story.entries)
        try write(seed, "README.md", Story.readme)
        t["m1"] = try commit(seed, "Start tidebook", "2026-02-20T09:00:00Z")
        var r2 = Story.reader
        r2[10] = "        return parse(data)  // the station header first"
        try write(seed, "src/reader.swift", r2)
        t["m2"] = try commit(seed, "Read the station header first (#3)", "2026-02-21T09:00:00Z")
        var e3 = Story.entries
        e3[17] = "    var entryCount = 0"
        try write(seed, "src/entries.swift", e3)
        t["m3"] = try commit(seed, "Keep the reading count in the header", "2026-02-22T09:00:00Z")
        try git(["push", "-q", origin, "main"], in: seed)
        try git(["clone", "-q", "file://" + origin, work])
        try git(["checkout", "-q", "-b", "batch-reads"], in: work)
        var ra = r2
        ra.replaceSubrange(9..<11, with: Story.mmap)
        try write(work, "src/reader.swift", ra)
        t["a1"] = try commit(work, "Map the tide file with mmap", "2026-03-01T10:05:00Z")
        let ea = e3 + Story.parser
        try write(work, "src/entries.swift", ea)
        t["a2"] = try commit(work, "Parse each entry", "2026-03-01T10:06:00Z")
        var ef = ea
        ef[25] = "        let fields = line.split(separator: \",\", omittingEmptySubsequences: false)"
        ef[26] = "        guard fields.count == 3, !fields[0].isEmpty else { return }"
        try write(work, "src/entries.swift", ef)
        t["a3"] = try commit(work, "fixup! Parse each entry", "2026-03-01T10:07:00Z")
        try git(["push", "-q", "origin", "batch-reads"], in: work)
        try git(["checkout", "-q", "main"], in: work)
        try write(work, "src/stations.swift", Story.stations)
        t["m4"] = try commit(work, "Name the stations", "2026-03-01T12:00:00Z")
        try git(["push", "-q", "origin", "main"], in: work)
        try git(["checkout", "-q", "-B", "batch-reads", "main"], in: work)
        var rb = r2
        rb.replaceSubrange(9..<11, with: Story.batch)
        try write(work, "src/reader.swift", rb)
        t["b1"] = try commit(work, "Read the tide file in batches\n\nBatches of 64 entries keep memory flat.", "2026-03-01T13:00:00Z")
        try write(work, "src/entries.swift", ef)
        t["b2"] = try commit(work, "Parse each entry", "2026-03-01T13:01:00Z")
        var el = ef
        el.insert("let entryLog = Logger(subsystem: \"tidebook\", category: \"entries\")", at: 2)
        try write(work, "src/entries.swift", el)
        t["b3"] = try commit(work, "Log each entry", "2026-03-01T13:02:00Z")
        try git(["revert", "--no-edit", t["b3"]!], in: work, date: "2026-03-01T13:03:00Z")
        t["b4"] = try git(["rev-parse", "HEAD"], in: work)
        var rm5 = Story.readme
        rm5[2] = "Reads tide files in batches, one station at a time."
        try write(work, "README.md", rm5)
        t["b5"] = try commit(work, "Mention batches in the README", "2026-03-01T13:04:00Z")
        try git(["push", "-q", "-f", "origin", "batch-reads"], in: work)
        try git(["checkout", "-q", "main"], in: work)
        var rmm = Story.readme
        rmm[2] = "Reads tide files and their station header."
        try write(work, "README.md", rmm)
        t["m5"] = try commit(work, "Rename the header field in the README", "2026-03-02T10:00:00Z")
        try git(["push", "-q", "origin", "main"], in: work)
        try git(["checkout", "-q", "batch-reads"], in: work)
        _ = try git(["merge", "--no-edit", "main"], in: work, date: "2026-03-02T11:00:00Z", check: false)
        var rr = Story.readme
        rr[2] = "Reads tide files in batches, with their station header."
        try write(work, "README.md", rr)
        try git(["add", "-A"], in: work)
        try git(["commit", "-q", "-m", "Merge branch 'main' into batch-reads"], in: work, date: "2026-03-02T11:00:00Z")
        t["mi"] = try git(["rev-parse", "HEAD"], in: work)
        var e6 = ef
        e6[28] = "        footer.entryCount += 1  // count each entry in the footer"
        try write(work, "src/entries.swift", e6)
        t["b6"] = try commit(work, "Write the count in the footer\n\nThe header no longer holds `entryCount`.", "2026-03-02T12:00:00Z")
        try git(["push", "-q", "origin", "batch-reads"], in: work)
        try git(["push", "-q", "origin", "batch-reads:refs/pull/7/head"], in: work)
        try git(["checkout", "-q", "main"], in: work)
        try git(["merge", "-q", "--squash", "batch-reads"], in: work)
        t["s1"] = try commit(work, "Read tides in batches (#7)", "2026-03-03T09:00:00Z")
        try git(["push", "-q", "origin", "main"], in: work)
        try git(["push", "-q", "origin", ":batch-reads"], in: work)
        try git(["branch", "-q", "-D", "batch-reads"], in: work)
        try git(["fetch", "-q", "--prune", "origin"], in: work)
        t["origin"] = "file://" + origin
        let data = try JSONSerialization.data(withJSONObject: t, options: [.sortedKeys, .prettyPrinted])
        try data.write(to: URL(fileURLWithPath: root + "/history-tokens.json"))
        return FixtureRepo(root: root, tokens: t)
    }

    /// `text` with `@name@`, `@name:7@`, `@into@` and `@support@` replaced.
    public func substitute(_ text: String, into: String, support: String) -> String {
        var out = text.replacingOccurrences(of: "@into@", with: into).replacingOccurrences(of: "@support@", with: support)
        for (name, sha) in tokens where name != "origin" {
            out = out.replacingOccurrences(of: "@\(name):7@", with: String(sha.prefix(7))).replacingOccurrences(of: "@\(name)@", with: sha)
        }
        return out
    }

    public func sha(_ name: String) -> String { tokens[name] ?? "" }
}
