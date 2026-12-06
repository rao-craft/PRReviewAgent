import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// prreview reaches GitHub only through git's `history`: it runs nothing but git, every git command refuses every
/// transport and none fetches or writes, its sources name no GitHub tool or token as code, and no child it starts is handed
/// a token.
final class NoGitHubTests: XCTestCase {
    static let forbidden = ["fetch", "clone", "ls-remote", "push", "remote", "update-ref", "gc", "repack"]

    func testEveryCommandOfABuildAndItsFollowUpsIsGitWithNoTransport() async throws {
        let bench = try Bench()
        _ = try await bench.call(PRReviewRequest(url: Bench.pull))
        _ = try await bench.call(PRReviewRequest(action: .file, url: Bench.pull, path: "src/reader.swift", depth: 3))
        let commands = bench.log.commands
        XCTAssertGreaterThan(commands.count, 50)
        for command in commands {
            XCTAssertEqual(command.tool, "git", command.line)
            let arguments = command.arguments
            XCTAssertTrue(zip(arguments, arguments.dropFirst()).contains { $0 == "-c" && $1 == "protocol.allow=never" }, command.line)
            XCTAssertFalse(Self.forbidden.contains(Self.subcommand(arguments)), command.line)
            XCTAssertFalse(command.line.contains("hash-object -w"), command.line)
            XCTAssertEqual(command.environment["GIT_NO_LAZY_FETCH"], "1", command.line)
            for (key, value) in command.environment {
                XCTAssertFalse(Self.tokenShaped(key) || Self.tokenShaped(value), command.line)
                XCTAssertFalse(["GH_TOKEN", "GITHUB_TOKEN", "GH_ENTERPRISE_TOKEN"].contains(key), command.line)
            }
        }
        XCTAssertFalse(bench.environment.contains { Self.tokenShaped($0.value) })
        XCTAssertEqual(bench.tripwire.tripped, "")
    }

    func testSourcesNameNoGitHubToolOrTokenAsCode() throws {
        let sources = FixtureRepo.repositoryRoot + "/Sources"
        let files = (FileManager.default.enumerator(atPath: sources)?.allObjects as? [String] ?? []).filter { $0.hasSuffix(".swift") }
        XCTAssertGreaterThan(files.count, 100)
        let literal = try NSRegularExpression(pattern: #""((?:[^"\\\n]|\\.)*)""#)
        var found: [String] = []
        for file in files {
            let text = try String(contentsOfFile: sources + "/" + file, encoding: .utf8)
            for line in text.split(separator: "\n").map(String.init) {
                let code = line.trimmingCharacters(in: .whitespaces)
                if code.hasPrefix("//") || code.hasPrefix("///") { continue }
                for match in literal.matches(in: line, range: NSRange(line.startIndex..., in: line)) {
                    guard let range = Range(match.range(at: 1), in: line) else { continue }
                    let value = String(line[range])
                    let prose = value.contains(" ")
                    if ["gh", "curl", "fetch"].contains(value) { found.append("\(file): \"\(value)\"") }
                    if !prose, value.contains("GH_TOKEN") { found.append("\(file): \"\(value)\"") }
                    if value.contains("hosts.yml") || value.contains("auth token") { found.append("\(file): \"\(value)\"") }
                    // The one use: a link to GitHub's API is refused, naming the page to give instead (§11.1).
                    if value.contains("api.github.com"), file != "PRReviewCore/Link/PullLink.swift" { found.append("\(file): \"\(value)\"") }
                }
            }
        }
        XCTAssertEqual(found, [])
    }

    /// The first argument past `-C <dir>` and `-c <key=value>`.
    static func subcommand(_ arguments: [String]) -> String {
        var index = 0
        while index < arguments.count, ["-C", "-c"].contains(arguments[index]) { index += 2 }
        return index < arguments.count ? arguments[index] : ""
    }

    static func tokenShaped(_ text: String) -> Bool {
        text.range(of: #"(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})"#, options: .regularExpression) != nil
    }
}
