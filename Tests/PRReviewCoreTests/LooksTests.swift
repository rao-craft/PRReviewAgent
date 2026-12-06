import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// prreview only looks: the host's checkout is the same after every action, the store is as git's `history` left it, and
/// prreview writes only under `support/trails` and `support/scratch`.
final class LooksTests: XCTestCase {
    /// A hash of a checkout's worktree and `.git`: refs, packed-refs, HEAD, config, index, FETCH_HEAD, the object listing,
    /// the files' status.
    func checkout(_ work: String) throws -> String {
        let git = work + "/.git"
        let root = FixtureRepo.shared.root
        var text = try Shell.git(["for-each-ref"], in: work, root: root)
        text += try Shell.git(["cat-file", "--batch-all-objects", "--batch-check"], in: work, root: root)
        text += try Shell.git(["status", "--porcelain", "--ignored"], in: work, root: root)
        // FETCH_HEAD too: the fixture's own, from making the checkout, is left as it was, and prreview fetches nothing.
        for name in ["packed-refs", "HEAD", "config", "index", "FETCH_HEAD"] {
            text += name + Digest.sha256((FileManager.default.contents(atPath: git + "/" + name)) ?? Data())
        }
        return Digest.sha256(text)
    }

    func files(under folder: String) -> [String] {
        (FileManager.default.enumerator(atPath: folder)?.allObjects as? [String] ?? []).filter { path in
            var directory: ObjCBool = false
            return FileManager.default.fileExists(atPath: folder + "/" + path, isDirectory: &directory) && !directory.boolValue
        }.sorted()
    }

    func testTheCheckoutTheStoreAndTheSupportFolderAfterEveryAction() async throws {
        let work = FixtureRepo.shared.work
        let before = try checkout(work)
        let bench = try Bench()
        _ = try await bench.call(PRReviewRequest(url: Bench.pull))
        XCTAssertEqual(try FakeHistory.snapshot(bench.store), bench.reading.snapshots.last, "the store is as `history` left it")
        let github = files(under: bench.support + "/github").map { path in
            path + " " + Digest.sha256(FileManager.default.contents(atPath: bench.support + "/github/" + path) ?? Data())
        }
        for request in [
            PRReviewRequest(action: .step, url: Bench.pull, step: 23),
            PRReviewRequest(action: .decision, url: Bench.pull, decision: 13),
            PRReviewRequest(action: .file, url: Bench.pull, path: "README.md", depth: 1),
            PRReviewRequest(action: .iteration, url: Bench.pull, iteration: 3),
            PRReviewRequest(action: .trail, url: Bench.pull + "/files"),
        ] {
            _ = try await bench.call(request)
            XCTAssertEqual(try checkout(work), before, "\(request)")
        }
        XCTAssertEqual(try checkout(work), before)
        XCTAssertEqual(try FakeHistory.snapshot(bench.store), bench.reading.snapshots.last)
        let after = files(under: bench.support + "/github").map { path in
            path + " " + Digest.sha256(FileManager.default.contents(atPath: bench.support + "/github/" + path) ?? Data())
        }
        XCTAssertEqual(after, github, "support/github is git's; prreview writes nothing there")
        let tops = try FileManager.default.contentsOfDirectory(atPath: bench.support).sorted()
        XCTAssertEqual(tops, ["github", "scratch", "trails"])
        XCTAssertEqual(bench.tripwire.tripped, "")
    }
}
