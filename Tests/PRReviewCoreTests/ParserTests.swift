import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// git's own outputs read: range-diff with every mark and an interdiff, blame's porcelain grouped into runs with the
/// boundary skipped, and diffs with renames, binaries, new and deleted files, a remerge-diff and `-U0`.
final class RangeDiffTests: XCTestCase {
    let old = ["aaaaaaa1" + String(repeating: "0", count: 32), "bbbbbbb2" + String(repeating: "0", count: 32), "ccccccc3" + String(repeating: "0", count: 32)]
    let new = ["ddddddd4" + String(repeating: "0", count: 32), "eeeeeee5" + String(repeating: "0", count: 32), "fffffff6" + String(repeating: "0", count: 32)]

    func testEveryMarkAndAnInterdiff() throws {
        let text = """
        1:  aaaaaaa < -:  ------- Map the file
        2:  bbbbbbb ! 1:  ddddddd Count entries
            @@ src/entries.swift
            -    let count = entries.count
            +    let count = batch.count
        3:  ccccccc = 2:  eeeeeee Keep the same
        -:  ------- > 3:  fffffff Write the footer
        """
        let parsed = try RangeDiff.parse(text, old: old, new: new)
        XCTAssertEqual(parsed.pairs.map(\.mark), [.dropped, .changed, .same, .added])
        XCTAssertEqual(parsed.pairs[0].old, old[0])
        XCTAssertNil(parsed.pairs[0].new)
        XCTAssertEqual(parsed.pairs[1].new, new[0])
        XCTAssertEqual(parsed.pairs[1].subject, "Count entries")
        XCTAssertEqual(parsed.pairs[1].interdiff?.contains("+    let count = batch.count"), true)
        XCTAssertNil(parsed.pairs[2].interdiff)
        XCTAssertNil(parsed.pairs[3].old)
    }

    func testAShaOutsideTheRangeIsAFault() {
        XCTAssertThrowsError(try RangeDiff.parse("1:  9999999 = 1:  ddddddd Same", old: old, new: new))
    }

    func testTheFixturesPairsFromAToB() async throws {
        let build = try await Built.shared.build()
        let fixture = build.bench.fixture
        let pairs = build.trail.iterations[2].value.rewrite?.pairs ?? []
        let short = { (name: String) in String(fixture.sha(name).prefix(7)) }
        XCTAssertEqual(pairs.first { $0.mark == .changed }?.old, short("a2"))
        XCTAssertEqual(pairs.first { $0.mark == .changed }?.new, short("b2"))
        XCTAssertEqual(pairs.filter { $0.mark == .dropped }.compactMap(\.old), [short("a1"), short("a3")])
        XCTAssertEqual(pairs.filter { $0.mark == .added }.compactMap(\.new), ["b1", "b3", "b4", "b5"].map(short))
        XCTAssertFalse(build.trail.iterations[2].value.rewrite?.interdiffs.isEmpty ?? true)
        XCTAssertEqual(build.bench.tripwire.tripped, "")
    }
}

final class BlameTests: XCTestCase {
    func testPorcelainGroupsRunsAndSkipsTheBoundary() {
        let a = String(repeating: "a", count: 40), b = String(repeating: "b", count: 40)
        let text = """
        \(a) 1 1 2
        author dev-one
        author-time 1772360400
        summary Map the file
        filename src/reader.swift
        \tline one
        \(a) 2 2
        \tline two
        \(b) 5 3 1
        author dev-two
        author-time 1772300000
        summary Start
        boundary
        filename src/reader.swift
        \tline three
        \(a) 3 4 1
        \tline four
        """
        let runs = Blame.parse(text)
        XCTAssertEqual(runs, [
            Blame.Run(commit: a, line: 1, end: 2, author: "dev-one", time: 1772360400, summary: "Map the file"),
            Blame.Run(commit: a, line: 4, end: 4, author: "dev-one", time: 1772360400, summary: "Map the file"),
        ])
    }
}

final class DiffParseTests: XCTestCase {
    func testRenamesBinariesNewDeletedAndZeroContext() {
        let text = """
        diff --git a/old.swift b/new.swift
        similarity index 90%
        rename from old.swift
        rename to new.swift
        index 1111111..2222222 100644
        --- a/old.swift
        +++ b/new.swift
        @@ -3 +3 @@
        -let a = 1
        +let a = 2
        diff --git a/logo.png b/logo.png
        new file mode 100644
        index 0000000..3333333
        Binary files /dev/null and b/logo.png differ
        diff --git a/gone.swift b/gone.swift
        deleted file mode 100644
        index 4444444..0000000
        --- a/gone.swift
        +++ /dev/null
        @@ -1,2 +0,0 @@
        -one
        -two
        diff --git a/fresh.swift b/fresh.swift
        new file mode 100644
        index 0000000..5555555
        --- /dev/null
        +++ b/fresh.swift
        @@ -0,0 +1 @@
        +three
        """
        let files = DiffParse.parse(text)
        XCTAssertEqual(files.map(\.path), ["new.swift", "logo.png", "gone.swift", "fresh.swift"])
        XCTAssertEqual(files[0].was, "old.swift")
        XCTAssertEqual(files[0].status, .renamed)
        XCTAssertEqual(files[0].hunks.first?.oldStart, 3)
        XCTAssertEqual(files[0].hunks.first?.oldCount, 1)
        XCTAssertEqual(files[0].hunks.first?.removed, [3])
        XCTAssertEqual(files[0].hunks.first?.added, [3])
        XCTAssertTrue(files[1].binary)
        XCTAssertEqual(files[1].status, .added)
        XCTAssertEqual(files[2].status, .deleted)
        XCTAssertEqual(files[2].hunks.first?.removedText, ["one", "two"])
        XCTAssertEqual(files[3].hunks.first?.addedText, ["three"])
    }

    func testTheFixturesRemergeDiffHoldsTheReadmeResolution() async throws {
        let build = try await Built.shared.build()
        let sync = build.trail.decision(13)
        XCTAssertEqual(sync.hunks.first?.path, "README.md")
        XCTAssertEqual(sync.hunks.first?.kind, .resolution)
        XCTAssertTrue(build.lines.contains { $0.contains("--remerge-diff") })
    }
}

final class ProcessTests: XCTestCase {
    func testAPastItsLimitAMissingToolAndClosedInput() async throws {
        let runner = ProcessRunner(environment: ["PATH": "/usr/bin:/bin"])
        let slow = await runner.run(Command("sleep", ["10"], seconds: 0.5))
        XCTAssertEqual(slow.ending, .timedOut)
        let missing = await runner.run(Command("no-such-tool-here", []))
        XCTAssertEqual(missing.ending, .missing)
        let read = await runner.run(Command("cat", [], seconds: 5))
        XCTAssertEqual(read.ending, .exited, "standard input is closed, so cat ends at once")
        XCTAssertEqual(read.out, "")
        let given = await runner.run(Command("cat", [], seconds: 5, input: CommandInput("one patch\n")))
        XCTAssertEqual(given.out, "one patch\n")
    }

    func testAChildIsToldNotToAsk() async {
        let runner = ProcessRunner(environment: ["PATH": "/usr/bin:/bin"])
        let result = await runner.run(Command("sh", ["-c", "echo $GIT_TERMINAL_PROMPT $GH_PROMPT_DISABLED"]))
        XCTAssertEqual(result.out, "0 1\n")
    }
}
