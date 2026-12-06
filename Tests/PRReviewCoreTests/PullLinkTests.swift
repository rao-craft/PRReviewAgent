import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// Every row of `Tests/Fixtures/links.json`: the forms a link takes, read into their parts, and the forms refused.
final class PullLinkTests: XCTestCase {
    struct Table: Decodable {
        struct Accepted: Decodable { var given: String; var owner: String; var name: String; var number: Int; var tail: String?; var fragment: String? }
        struct Refused: Decodable { var given: String; var kind: String }
        var accepted: [Accepted]
        var refused: [Refused]
    }

    func table() throws -> Table {
        let text = FixtureRepo.shared.substitute(try String(contentsOfFile: FixtureRepo.fixtures + "/links.json", encoding: .utf8), into: "", support: "")
        return try JSONDecoder().decode(Table.self, from: Data(text.utf8))
    }

    func testEveryAcceptedFormReadsItsParts() throws {
        let rows = try table().accepted
        XCTAssertGreaterThanOrEqual(rows.count, 16)
        for row in rows {
            let link = try PullLink.parse(row.given)
            XCTAssertEqual(link.repository.owner, row.owner, row.given)
            XCTAssertEqual(link.repository.name, row.name, row.given)
            XCTAssertEqual(link.number, row.number, row.given)
            XCTAssertEqual(link.tail, row.tail, row.given)
            XCTAssertEqual(link.fragment, row.fragment, row.given)
        }
    }

    func testEveryRefusedFormKeepsItsKind() throws {
        for row in try table().refused {
            XCTAssertThrowsError(try PullLink.parse(row.given), row.given) { error in
                XCTAssertEqual((error as? PRReviewError)?.kind.rawValue, row.kind, row.given)
            }
        }
    }

    func testAnAPILinkNamesThePageToGiveInstead() throws {
        XCTAssertThrowsError(try PullLink.parse("https://api.github.com/repos/harbor/tidebook/pulls/7")) { error in
            XCTAssertEqual((error as? PRReviewError)?.reasons.first?.contains("`https://github.com/harbor/tidebook/pull/7`"), true)
        }
    }

    func testTheRestIsKeptAsGivenAndTheQueryIsSet() throws {
        let link = try PullLink.parse("https://github.com/harbor/tidebook/pull/7/files?w=1#diff-abc")
        XCTAssertEqual(link.rest, "/files?w=1#diff-abc")
        XCTAssertEqual(link.query, "w=1")
        XCTAssertTrue(link.focuses)
        XCTAssertFalse(try PullLink.parse("harbor/tidebook#7").focuses)
    }
}
