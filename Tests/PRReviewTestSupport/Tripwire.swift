//  WHAT: The tripwire every test runs under: a PATH whose `gh` and `curl` log that they were run and fail loudly, and the
//        log a test's tearDown holds empty.

import Foundation

public struct Tripwire: Sendable {
    public let log: String
    public let home: String

    public init() throws {
        let folder = try FixtureRepo.temporary("tripwire")
        log = folder + "/tripwire.log"
        home = folder
        FileManager.default.createFile(atPath: log, contents: Data())
    }

    public static var bin: String { FixtureRepo.fixtures + "/tripwire/bin" }

    /// The environment prreview's runner is given in a test.
    public var environment: [String: String] {
        ["PATH": Self.bin + ":/usr/bin:/bin", "PRREVIEW_TRIPWIRE": log, "HOME": home, "TMPDIR": NSTemporaryDirectory()]
    }

    /// What the tripwire logged: every gh or curl run.
    public var tripped: String { (try? String(contentsOfFile: log, encoding: .utf8)) ?? "" }
}
