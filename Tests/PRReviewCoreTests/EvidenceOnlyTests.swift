import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// Every string of every answer of every action over the fixture is evidence: a piece of a record, of `history`'s
/// manifest, of the fixture's shas, of what git printed, or of the call's own link; or an id, a sha, a time, a date or a
/// declared word. prreview says no reason of its own.
final class EvidenceOnlyTests: XCTestCase {
    func testEveryStringOfEveryAnswerIsEvidence() async throws {
        let bench = try Bench()
        let url = Bench.pull + "#discussion_r101"
        var answers = [try await bench.call(PRReviewRequest(url: url))]
        let trail = try bench.kept()
        for id in 1...trail.steps.count { answers.append(try await bench.call(PRReviewRequest(action: .step, url: url, step: id))) }
        for id in 1...trail.decisions.count { answers.append(try await bench.call(PRReviewRequest(action: .decision, url: url, decision: id))) }
        for id in 1...trail.iterations.count { answers.append(try await bench.call(PRReviewRequest(action: .iteration, url: url, iteration: id))) }
        for path in trail.index.files { answers.append(try await bench.call(PRReviewRequest(action: .file, url: url, path: path, depth: 1))) }

        // Every string the sources hold, each whole and as text to search.
        var sources: [String] = [url]
        let records = bench.support + "/github/harbor/tidebook/pull/7/records"
        for file in try FileManager.default.contentsOfDirectory(atPath: records) {
            let data = try Data(contentsOf: URL(fileURLWithPath: records + "/" + file))
            sources += Self.strings(in: try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]))
        }
        let manifest = try FakeHistory.answerText("base", into: bench.support + "/github", support: bench.support)
        sources += Self.strings(in: try JSONSerialization.jsonObject(with: Data(manifest.utf8)))
        sources += bench.fixture.tokens.values
        sources += bench.log.outputs
        // Each command as a `read` names it: git and its arguments, past `-C` and `-c`.
        for command in bench.log.commands {
            var arguments = command.arguments[...]
            while let first = arguments.first, first == "-C" || first == "-c" { arguments = arguments.dropFirst(2) }
            sources.append((["git"] + arguments).joined(separator: " "))
        }
        sources += try FakeHistory.answerText("base", into: "", support: "").split(separator: "\n").map(String.init)
        let run = FixtureRepo.fixtures + "/git/run-9002.json"
        sources += Self.strings(in: try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: run))))
        let haystack = sources.joined(separator: "\u{1}")

        var words: Set<String> = []
        func add<E: CaseIterable & RawRepresentable>(_ type: E.Type) where E.RawValue == String { words.formUnion(E.allCases.map(\.rawValue)) }
        add(StepKind.self); add(DecisionKind.self); add(DecisionBasis.self); add(OutcomeFact.self); add(GapKind.self); add(HunkKind.self)
        add(HunkRole.self); add(SourceKind.self); add(MentionKind.self); add(PairMark.self); add(LinkBasis.self); add(LinkTarget.self)
        add(PullState.self); add(EndHow.self); add(ReadAs.self); add(Visibility.self); add(ViewerRole.self); add(FileStatus.self)
        add(CheckConclusion.self); add(CheckState.self); add(CloseBasis.self); add(ReviewState.self); add(Side.self); add(StepBasis.self)
        add(RecordName.self); add(PRReviewAction.self)

        // An id, a sha, a time, a date, a trail id, or a commit's page named by its sha.
        let shaped = try NSRegularExpression(pattern: #"^([0-9a-f]{7}|[0-9a-f]{40}|\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}:\d{2}Z)?|[\w.-]+/[\w.-]+#\d+@[0-9a-f]{7}\.[0-9a-f]{6}|https://github\.com/[\w.-]+/[\w.-]+/commit/[0-9a-f]{40})$"#)
        // Pieces of evidence joined: a check's name and conclusion, a run's failed step and its log, a push's two shas.
        let joints = try NSRegularExpression(pattern: #" → |: | \(|\)\n|\)|\n"#)
        func evidence(_ text: String) -> Bool {
            text.isEmpty || words.contains(text) || haystack.contains(text)
                || shaped.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }
        var said: [String] = []
        for answer in answers {
            let object = try JSONSerialization.jsonObject(with: CanonicalJSON.data(answer))
            for text in Self.strings(in: object) {
                if evidence(text) { continue }
                // Lines git printed indented (range-diff's interdiff), each line evidence.
                let lines = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                if lines.count > 1, lines.allSatisfy(evidence) { continue }
                let marked = joints.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "\u{1}")
                let pieces = marked.split(separator: "\u{1}").map(String.init)
                if pieces.count > 1, pieces.allSatisfy(evidence) { continue }
                said.append(text)
            }
        }
        XCTAssertEqual(Array(Set(said)).sorted(), [], "strings that are no evidence")
        XCTAssertEqual(bench.tripwire.tripped, "")
    }

    static func strings(in value: Any) -> [String] {
        switch value {
        case let text as String: return [text]
        case let list as [Any]: return list.flatMap { strings(in: $0) }
        case let object as [String: Any]: return object.values.flatMap { strings(in: $0) }
        default: return []
        }
    }
}
