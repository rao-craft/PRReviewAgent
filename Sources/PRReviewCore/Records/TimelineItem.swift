//  WHAT: One event of the pull request's timeline, read from GraphQL's `timelineItems` (signed in) or REST's
//        `issues/N/timeline` (anonymously) into one shape: what it is to the trail (a step of a kind, a pushed commit
//        for the moved check, a review, an issue comment, or skipped), its type and id, when and by whom, and the
//        fields its kind carries. The two tables below are the one place a `__typename` or an `event` is named.
//  PIN:  NOTHING IS DROPPED UNKNOWN (2026-12-06). A `__typename` or `event` neither table names is `other`, kept with its
//        type and id, so an event GitHub adds later still reaches the trail.

import Foundation

public struct TimelineItem: Sendable, Equatable {
    /// What the item is to the trail.
    public enum Role: Sendable, Equatable {
        /// A step of this kind.
        case step(StepKind)
        /// A pushed commit (`PullRequestCommit`, `committed`): read only for the moved check.
        case pushed
        /// A review (GraphQL `PullRequestReview`): the review step, signed in.
        case review
        /// An issue comment (GraphQL `IssueComment`): the comment step, signed in.
        case issueComment
        /// REST items whose records are their own (`reviewed`, `commented`, `line-commented`, `commit-commented`).
        case skipped
    }

    /// An issue or pull request an event names.
    public struct Named: Sendable, Equatable {
        public var number: Int?
        public var url: String?
        public var repository: String?
        public var title: String?
        public var state: String?
        public var body: String?
        public var isPull: Bool

        public init(number: Int?, url: String?, repository: String?, title: String? = nil, state: String? = nil, body: String? = nil,
                    isPull: Bool = false) {
            self.number = number; self.url = url; self.repository = repository; self.title = title; self.state = state; self.body = body
            self.isPull = isPull
        }
    }

    public var role: Role
    /// The `__typename`, or the REST `event`.
    public var type: String
    /// The node id; REST's `node_id`, else its `id`.
    public var id: String
    public var at: String?
    public var actor: String?
    /// A force push's heads; a pushed commit's sha is `after`.
    public var before: String?
    public var after: String?
    /// A title's or base's value before and after.
    public var previous: String?
    public var current: String?
    /// A review request's reviewer: a login or a team's name.
    public var requested: String?
    public var label: String?
    public var assignee: String?
    public var milestone: String?
    /// The issue or pull request a reference or link names.
    public var named: Named?
    public var willClose: Bool?
    /// A referenced or merge commit.
    public var commit: String?
    public var dismissal: String?
    public var dismissedReview: Int?
    // A review or an issue comment, read from GraphQL.
    public var databaseId: Int?
    public var url: String?
    public var author: String?
    public var state: String?
    public var body: String?
    public var lastEditedAt: String?
    public var reviewCommit: String?

    public init(role: Role, type: String, id: String) { self.role = role; self.type = type; self.id = id }

    /// The step kind of each GraphQL `__typename` the timeline query asks for by fragment (GitAgent's
    /// `GitHistoryTimeline`); `PullRequestCommit`, `PullRequestReview` and `IssueComment` are read by role.
    public static let graphQL: [String: StepKind] = [
        "HeadRefForcePushedEvent": .forcePush, "BaseRefForcePushedEvent": .basePush, "BaseRefChangedEvent": .base,
        "AutomaticBaseChangeSucceededEvent": .base, "RenamedTitleEvent": .title, "ReadyForReviewEvent": .ready,
        "ConvertToDraftEvent": .draft, "ReviewRequestedEvent": .request, "ReviewRequestRemovedEvent": .unrequest,
        "ReviewDismissedEvent": .dismissed, "LabeledEvent": .label, "UnlabeledEvent": .unlabel, "AssignedEvent": .assign,
        "UnassignedEvent": .unassign, "MilestonedEvent": .milestone, "DemilestonedEvent": .demilestone,
        "CrossReferencedEvent": .reference, "ReferencedEvent": .commitReference, "ConnectedEvent": .link,
        "DisconnectedEvent": .unlink, "MergedEvent": .merged, "ClosedEvent": .closed, "ReopenedEvent": .reopened,
        "HeadRefDeletedEvent": .branchDeleted, "HeadRefRestoredEvent": .branchRestored, "AutoMergeEnabledEvent": .autoMerge,
        "AutoMergeDisabledEvent": .autoMergeOff,
    ]

    /// The `__typename`s read by role, not by kind.
    public static let graphQLRoles: [String: Role] = ["PullRequestCommit": .pushed, "PullRequestReview": .review, "IssueComment": .issueComment]

    /// The step kind of each REST timeline `event`.
    public static let rest: [String: StepKind] = [
        "head_ref_force_pushed": .forcePush, "base_ref_force_pushed": .basePush, "base_ref_changed": .base,
        "automatic_base_change_succeeded": .base, "renamed": .title, "ready_for_review": .ready, "convert_to_draft": .draft,
        "review_requested": .request, "review_request_removed": .unrequest, "review_dismissed": .dismissed, "labeled": .label,
        "unlabeled": .unlabel, "assigned": .assign, "unassigned": .unassign, "milestoned": .milestone, "demilestoned": .demilestone,
        "cross-referenced": .reference, "referenced": .commitReference, "connected": .link, "disconnected": .unlink,
        "merged": .merged, "closed": .closed, "reopened": .reopened, "head_ref_deleted": .branchDeleted,
        "head_ref_restored": .branchRestored, "auto_merge_enabled": .autoMerge, "auto_merge_disabled": .autoMergeOff,
    ]

    /// The REST events read by role, not by kind.
    public static let restRoles: [String: Role] = [
        "committed": .pushed, "reviewed": .skipped, "commented": .skipped, "line-commented": .skipped, "commit-commented": .skipped,
    ]

    /// The step kind it gives, when it is a step.
    public var kind: StepKind? {
        if case .step(let kind) = role { return kind }
        return nil
    }
}
