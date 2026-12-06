import Foundation
import PRReviewCore
import PRReviewTestSupport
import XCTest

/// The GraphQL and REST timelines read into steps: every fragment and every REST event to its kind, an unknown type to
/// `other` keeping its name, and the GraphQL column the same list GitAgent's query asks for.
final class TimelineRecordTests: XCTestCase {
    func testTheGraphQLColumnIsTheFragmentListGitsQueryAsksFor() throws {
        let listed = try String(contentsOfFile: FakeHistory.folder + "/graphql-fragments.txt", encoding: .utf8)
            .split(separator: "\n").map(String.init).filter { !$0.isEmpty }
        XCTAssertEqual(Set(listed), Set(TimelineItem.graphQL.keys))
        XCTAssertEqual(listed.count, TimelineItem.graphQL.count)
    }

    func testEveryRESTEventHasTheKindItsGraphQLTwinHas() {
        let pairs: [(String, String)] = [
            ("head_ref_force_pushed", "HeadRefForcePushedEvent"), ("renamed", "RenamedTitleEvent"), ("ready_for_review", "ReadyForReviewEvent"),
            ("review_requested", "ReviewRequestedEvent"), ("labeled", "LabeledEvent"), ("cross-referenced", "CrossReferencedEvent"),
            ("connected", "ConnectedEvent"), ("merged", "MergedEvent"), ("closed", "ClosedEvent"), ("head_ref_deleted", "HeadRefDeletedEvent"),
        ]
        for (rest, graphQL) in pairs { XCTAssertEqual(TimelineItem.rest[rest], TimelineItem.graphQL[graphQL], rest) }
        XCTAssertEqual(Set(TimelineItem.rest.values), Set(TimelineItem.graphQL.values))
    }

    func testTwoPagesReadAsOneListAndAnUnknownTypeIsOther() throws {
        let one = #"[{"__typename":"LabeledEvent","id":"L1","createdAt":"2026-03-01T10:32:00Z","actor":{"login":"dev-one"},"label":{"name":"performance"}}]"#
        let two = #"[{"__typename":"ProjectV2ItemStatusChangedEvent","id":"P1","createdAt":"2026-03-01T10:40:00Z"},{"__typename":"ClosedEvent","id":"C1","createdAt":"2026-03-03T09:00:30Z","actor":{"login":"dev-two"}}]"#
        let pages = try [one, two].map { try JSONSerialization.jsonObject(with: Data($0.utf8)) as! [Any] }
        let joined = try JSONSerialization.data(withJSONObject: pages.flatMap { $0 })
        let items = try JSONDecoder().decode(TimelineRecord.self, from: joined).items
        XCTAssertEqual(items.map(\.id), ["L1", "P1", "C1"])
        XCTAssertEqual(items.map(\.kind), [.label, .other, .closed])
        XCTAssertEqual(items[1].type, "ProjectV2ItemStatusChangedEvent")
        let rest = #"[{"event":"moved_columns_in_project","id":5,"created_at":"2026-03-01T10:40:00Z"},{"event":"reviewed","id":6}]"#
        let restItems = try JSONDecoder().decode(TimelineRestRecord.self, from: Data(rest.utf8)).items
        XCTAssertEqual(restItems.first?.kind, .other)
        XCTAssertEqual(restItems.first?.type, "moved_columns_in_project")
        XCTAssertEqual(restItems.last?.role, .skipped, "a REST review is read from reviews.json")
    }

    func testTheFixturesTimelineGivesItsSteps() throws {
        let text = FixtureRepo.shared.substitute(try String(contentsOfFile: FakeHistory.folder + "/base/records/timeline.json", encoding: .utf8), into: "/x", support: "/x")
        let items = try JSONDecoder().decode(TimelineRecord.self, from: Data(text.utf8)).items
        XCTAssertEqual(items.first?.kind, .forcePush)
        XCTAssertEqual(items.filter { $0.role == .pushed }.count, 7, "GitHub lists the head's commits only: b1–b5, mi, b6")
        XCTAssertFalse(items.contains { $0.kind == .other })
    }
}
