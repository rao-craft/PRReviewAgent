import Foundation
import GraniteAgents
import PRReviewAgent
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// `Schema/prreview.input.schema.json` and `Schema/prreview.answer.schema.json` are what the package says: the input as
/// Craft's `AgentSchemaFiles` writes it, the answer in its own shape over `granite-answer/1`. `PRREVIEW_UPDATE_GOLDEN=1`
/// writes them again.
final class SchemaGoldenTests: XCTestCase {
    static let base = "https://github.com/rao-craft/PRReviewAgent/blob/main/Schema/"
    static let answerStandard = "https://github.com/riteshpakala/Granite/blob/main/Schema/granite-agent-answer.schema.json"

    static func files() throws -> [(String, Data)] {
        let package = AnyAgentPackage(PRReviewAgent.self)
        var input = try JSONSerialization.jsonObject(with: package.schema.jsonSchema(notes: package.fields, hiding: [AnyAgentPackage.directoryField]))
            as? [String: Any] ?? [:]
        input["$schema"] = "https://json-schema.org/draft/2020-12/schema"
        input["$id"] = base + "prreview.input.schema.json"
        input["title"] = "What prreview takes (craft-agent/1)"
        input["description"] = "Every field a call to prreview may give; `directory` is Craft's, never the model's."
        var answer = try JSONSerialization.jsonObject(with: package.output.jsonSchema()) as? [String: Any] ?? [:]
        answer["$schema"] = "https://json-schema.org/draft/2020-12/schema"
        answer["$id"] = base + "prreview.answer.schema.json"
        answer["title"] = "What prreview answers (granite-answer/1)"
        answer["description"] = "A granite-answer/1 answer: `paths` always empty, the action that ran, and the keys that action gives."
        answer["allOf"] = [["$ref": answerStandard]]
        return [("prreview.input.schema.json", try pretty(input)), ("prreview.answer.schema.json", try pretty(answer))]
    }

    static func pretty(_ object: [String: Any]) throws -> Data {
        var data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        data.append(0x0A)
        return data
    }

    func testTheSchemaFilesAreWhatThePackageSays() throws {
        let folder = FixtureRepo.repositoryRoot + "/Schema/"
        for (name, data) in try Self.files() {
            if ProcessInfo.processInfo.environment["PRREVIEW_UPDATE_GOLDEN"] == "1" {
                try data.write(to: URL(fileURLWithPath: folder + name))
                continue
            }
            let kept = FileManager.default.contents(atPath: folder + name)
            XCTAssertEqual(kept, data, "\(name) differs from what the package says: run with PRREVIEW_UPDATE_GOLDEN=1")
        }
    }

    func testTheInputHidesDirectoryAndNotesEveryField() throws {
        let input = try JSONSerialization.jsonObject(with: Self.files()[0].1) as? [String: Any]
        let properties = input?["properties"] as? [String: [String: Any]] ?? [:]
        XCTAssertNil(properties["directory"])
        XCTAssertEqual(Set(properties.keys), ["action", "url", "number", "repository", "trail", "step", "decision", "iteration", "path", "depth", "page"])
        XCTAssertTrue(properties.values.allSatisfy { ($0["description"] as? String)?.isEmpty == false })
        XCTAssertEqual(properties["action"]?["enum"] as? [String], PRReviewAction.allCases.map(\.rawValue))
    }
}
