//  WHAT: REST `issues/N/timeline`, every page (read only anonymously, since GraphQL answers no anonymous caller), read
//        into `TimelineItem`s. A force push carries its `commit_id` as the head it put in place and never a before
//        (§20, risk 1).

import Foundation

public struct TimelineRestRecord: Decodable, Sendable, Equatable {
    struct Event: Decodable {
        struct Rename: Decodable { var from: String?; var to: String? }
        struct Team: Decodable { var name: String? }
        struct Label: Decodable { var name: String? }
        struct Milestone: Decodable { var title: String? }
        struct Dismissed: Decodable {
            enum CodingKeys: String, CodingKey { case reviewId = "review_id", dismissalMessage = "dismissal_message" }
            var reviewId: Int?
            var dismissalMessage: String?
        }
        struct Source: Decodable {
            struct Issue: Decodable {
                struct Repo: Decodable {
                    enum CodingKeys: String, CodingKey { case fullName = "full_name" }
                    var fullName: String?
                }
                enum CodingKeys: String, CodingKey { case number, title, state, body, repository, htmlUrl = "html_url", pullRequest = "pull_request" }
                struct Marker: Decodable {}
                var number: Int?
                var title: String?
                var state: String?
                var body: String?
                var htmlUrl: String?
                var repository: Repo?
                var pullRequest: Marker?
            }
            var issue: Issue?
        }
        struct Committer: Decodable { var date: String? }
        enum CodingKeys: String, CodingKey {
            case event, id, actor, rename, label, assignee, milestone, source, sha, committer
            case nodeId = "node_id", createdAt = "created_at", commitId = "commit_id", requestedReviewer = "requested_reviewer"
            case requestedTeam = "requested_team", dismissedReview = "dismissed_review"
        }
        var event: String?
        var id: Int?
        var nodeId: String?
        var createdAt: String?
        var actor: GitHubUser?
        var commitId: String?
        var rename: Rename?
        var requestedReviewer: GitHubUser?
        var requestedTeam: Team?
        var label: Label?
        var assignee: GitHubUser?
        var milestone: Milestone?
        var dismissedReview: Dismissed?
        var source: Source?
        var sha: String?
        var committer: Committer?
    }

    public var items: [TimelineItem]

    public init(from decoder: Decoder) throws {
        let events = try [Event](from: decoder)
        items = events.enumerated().map { index, event in Self.item(event, index: index) }
    }

    static func item(_ event: Event, index: Int) -> TimelineItem {
        let name = event.event ?? "unknown"
        let role: TimelineItem.Role = TimelineItem.restRoles[name] ?? TimelineItem.rest[name].map { .step($0) } ?? .step(.other)
        let id = event.nodeId ?? event.id.map(String.init) ?? "\(name)-\(index)"
        var item = TimelineItem(role: role, type: name, id: id)
        item.at = event.createdAt
        item.actor = event.actor?.login
        switch name {
        case "committed":
            item.after = event.sha
            item.at = event.committer?.date
        case "head_ref_force_pushed", "base_ref_force_pushed":
            item.after = event.commitId
        case "renamed":
            item.previous = event.rename?.from
            item.current = event.rename?.to
        case "review_requested", "review_request_removed":
            item.requested = event.requestedReviewer?.login ?? event.requestedTeam?.name
        case "review_dismissed":
            item.dismissal = event.dismissedReview?.dismissalMessage
            item.dismissedReview = event.dismissedReview?.reviewId
        case "labeled", "unlabeled":
            item.label = event.label?.name
        case "assigned", "unassigned":
            item.assignee = event.assignee?.login
        case "milestoned", "demilestoned":
            item.milestone = event.milestone?.title
        case "referenced", "merged":
            item.commit = event.commitId
        case "cross-referenced", "connected", "disconnected":
            if let issue = event.source?.issue {
                item.named = TimelineItem.Named(number: issue.number, url: issue.htmlUrl, repository: issue.repository?.fullName,
                                                title: issue.title, state: issue.state, body: issue.body, isPull: issue.pullRequest != nil)
            }
        default: break
        }
        return item
    }
}
