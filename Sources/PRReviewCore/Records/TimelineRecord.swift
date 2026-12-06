//  WHAT: GraphQL `GitHistoryTimeline`, every page's `timelineItems.nodes` as one array, read into `TimelineItem`s in the
//        order GitHub gave them.

import Foundation

public struct TimelineRecord: Decodable, Sendable, Equatable {
    /// One node, every field any fragment asks for.
    struct Node: Decodable {
        struct Requested: Decodable { var login: String?; var name: String? }
        struct Label: Decodable { var name: String? }
        struct ReviewRef: Decodable { var databaseId: Int? }
        struct Source: Decodable {
            enum CodingKeys: String, CodingKey { case typename = "__typename", number, url, repository }
            var typename: String?
            var number: Int?
            var url: String?
            var repository: GitHubNameWithOwner?
        }
        enum CodingKeys: String, CodingKey {
            case typename = "__typename", id, commit, createdAt, actor, beforeCommit, afterCommit, previousRefName, currentRefName
            case oldBase, newBase, previousTitle, currentTitle, requestedReviewer, databaseId, url, author, state, body, submittedAt
            case lastEditedAt, dismissalMessage, review, label, assignee, milestoneTitle, willCloseTarget, source, subject
            case commitRepository, mergeRefName
        }
        var typename: String
        var id: String?
        var commit: GitHubOid?
        var createdAt: String?
        var actor: GitHubUser?
        var beforeCommit: GitHubOid?
        var afterCommit: GitHubOid?
        var previousRefName: String?
        var currentRefName: String?
        var oldBase: String?
        var newBase: String?
        var previousTitle: String?
        var currentTitle: String?
        var requestedReviewer: Requested?
        var databaseId: Int?
        var url: String?
        var author: GitHubUser?
        var state: String?
        var body: String?
        var submittedAt: String?
        var lastEditedAt: String?
        var dismissalMessage: String?
        var review: ReviewRef?
        var label: Label?
        var assignee: GitHubUser?
        var milestoneTitle: String?
        var willCloseTarget: Bool?
        var source: Source?
        var subject: Source?
        var commitRepository: GitHubNameWithOwner?
        var mergeRefName: String?
    }

    public var items: [TimelineItem]

    public init(from decoder: Decoder) throws {
        let nodes = try [Node](from: decoder)
        items = nodes.enumerated().map { index, node in Self.item(node, index: index) }
    }

    /// `node` as the trail reads it; `pull` is this pull request's own url, so a link names its other side.
    static func item(_ node: Node, index: Int) -> TimelineItem {
        let role: TimelineItem.Role = TimelineItem.graphQLRoles[node.typename] ?? TimelineItem.graphQL[node.typename].map { .step($0) } ?? .step(.other)
        var item = TimelineItem(role: role, type: node.typename, id: node.id ?? "\(node.typename)-\(index)")
        item.at = node.createdAt ?? node.submittedAt
        item.actor = node.actor?.login
        switch node.typename {
        case "PullRequestCommit":
            item.after = node.commit?.oid
            item.at = node.commit?.committedDate
        case "HeadRefForcePushedEvent", "BaseRefForcePushedEvent":
            item.before = node.beforeCommit?.oid
            item.after = node.afterCommit?.oid
        case "BaseRefChangedEvent":
            item.previous = node.previousRefName
            item.current = node.currentRefName
        case "AutomaticBaseChangeSucceededEvent":
            item.previous = node.oldBase
            item.current = node.newBase
        case "RenamedTitleEvent":
            item.previous = node.previousTitle
            item.current = node.currentTitle
        case "ReviewRequestedEvent", "ReviewRequestRemovedEvent":
            item.requested = node.requestedReviewer?.login ?? node.requestedReviewer?.name
        case "PullRequestReview":
            item.databaseId = node.databaseId
            item.url = node.url
            item.author = node.author?.login
            item.state = node.state
            item.body = node.body
            item.lastEditedAt = node.lastEditedAt
            item.reviewCommit = node.commit?.oid
            item.at = node.submittedAt ?? node.createdAt
        case "IssueComment":
            item.databaseId = node.databaseId
            item.url = node.url
            item.author = node.author?.login
            item.body = node.body
            item.lastEditedAt = node.lastEditedAt
        case "ReviewDismissedEvent":
            item.dismissal = node.dismissalMessage
            item.dismissedReview = node.review?.databaseId
        case "LabeledEvent", "UnlabeledEvent":
            item.label = node.label?.name
        case "AssignedEvent", "UnassignedEvent":
            item.assignee = node.assignee?.login
        case "MilestonedEvent", "DemilestonedEvent":
            item.milestone = node.milestoneTitle
        case "CrossReferencedEvent":
            item.willClose = node.willCloseTarget
            item.named = node.source.map(named)
        case "ReferencedEvent", "MergedEvent":
            item.commit = node.commit?.oid
        case "ConnectedEvent", "DisconnectedEvent":
            // The side that is not this pull request is the linked item: the issue, when one side is.
            let sides = [node.source, node.subject].compactMap { $0 }
            let issue = sides.first { $0.typename == "Issue" || ($0.repository != nil && $0.typename != "PullRequest") }
            item.named = (issue ?? sides.last).map(named)
        default: break
        }
        return item
    }

    static func named(_ source: Node.Source) -> TimelineItem.Named {
        TimelineItem.Named(number: source.number, url: source.url, repository: source.repository?.nameWithOwner,
                           isPull: source.typename == "PullRequest")
    }
}
