//  WHAT: Everything one build reads, gathered before any rule runs: how `history` read GitHub, the pull request's
//        record, its events, reviews, comments, threads, edits, logins, checks and REST-walked commits, the git layer,
//        which shas the store serves, and the gaps the gathering itself found. The rules read this and nothing else.

import Foundation

public struct Gathered: Sendable {
    /// One review, from the GraphQL timeline (signed in) or `reviews.json` (anonymously).
    public struct Review: Sendable, Equatable {
        public var id: Int
        public var node: String?
        public var by: String?
        public var state: ReviewState?
        public var body: String
        public var at: String
        public var commit: String?
        public var url: String?
        public init(id: Int, node: String?, by: String?, state: ReviewState?, body: String, at: String, commit: String?, url: String?) {
            self.id = id; self.node = node; self.by = by; self.state = state; self.body = body; self.at = at; self.commit = commit
            self.url = url
        }
    }

    /// One issue comment, from the GraphQL timeline (signed in) or `issue-comments.json` (anonymously).
    public struct Comment: Sendable, Equatable {
        public var id: Int
        public var node: String?
        public var by: String?
        public var body: String
        public var at: String
        public var url: String?
        public init(id: Int, node: String?, by: String?, body: String, at: String, url: String?) {
            self.id = id; self.node = node; self.by = by; self.body = body; self.at = at; self.url = url
        }
    }

    /// A commit only GitHub's REST API served (its head was not in the store).
    public struct RestCommit: Sendable, Equatable {
        public var commit: GitCommit
        public var files: [GitFile]
        /// Paths REST named without a patch.
        public var unpatched: [String]
        public var iteration: Int
        public init(commit: GitCommit, files: [GitFile], unpatched: [String], iteration: Int) {
            self.commit = commit; self.files = files; self.unpatched = unpatched; self.iteration = iteration
        }
    }

    /// One force push, in timeline order, with the iteration it ended and the one it started.
    public struct Push: Sendable, Equatable {
        public var item: TimelineItem
        /// 1-based: force push j ends iteration j and starts j+1.
        public var index: Int
        public init(item: TimelineItem, index: Int) { self.item = item; self.index = index }
    }

    public var repository: String
    public var number: Int
    public var history: GitHistoryView.History
    public var access: GitHistoryView.Access
    public var pull: PullRecord
    /// `as` is gh or token.
    public var signedIn: Bool
    public var header: HeaderRecord?
    /// Steps from the timeline (GraphQL or REST), force pushes included, reviews and comments not.
    public var events: [TimelineItem]
    public var pushes: [Push]
    public var reviews: [Review]
    public var comments: [Comment]
    public var reviewComments: [ReviewCommentsRecord.Item]
    /// Nil anonymously.
    public var threads: [ThreadsRecord.Thread]?
    public var edits: EditsRecord?
    /// Sha → the GitHub login `commits.json` names as its author.
    public var logins: [String: String]
    public var checks: ChecksRecord?
    public var rest: [RestCommit]
    public var files: FilesRecord?
    public var layer: KeptGit
    /// The heads `H_1…H_K` (nil: GitHub kept none, or read anonymously).
    public var heads: [String?]
    /// `H`, `pull.json`'s head.
    public var head: String
    /// Gaps found while gathering: unserved, lost, base-rewritten, moved, truncated, anonymous, merge-unknown, rest-patch.
    public var gaps: [PRGap]

    public init(repository: String, number: Int, history: GitHistoryView.History, access: GitHistoryView.Access, pull: PullRecord,
                signedIn: Bool, header: HeaderRecord?, events: [TimelineItem], pushes: [Push], reviews: [Review], comments: [Comment],
                reviewComments: [ReviewCommentsRecord.Item], threads: [ThreadsRecord.Thread]?, edits: EditsRecord?,
                logins: [String: String], checks: ChecksRecord?, rest: [RestCommit], files: FilesRecord?, layer: KeptGit,
                heads: [String?], head: String, gaps: [PRGap]) {
        self.repository = repository; self.number = number; self.history = history; self.access = access; self.pull = pull
        self.signedIn = signedIn; self.header = header; self.events = events; self.pushes = pushes; self.reviews = reviews
        self.comments = comments; self.reviewComments = reviewComments; self.threads = threads; self.edits = edits
        self.logins = logins; self.checks = checks; self.rest = rest; self.files = files; self.layer = layer; self.heads = heads
        self.head = head; self.gaps = gaps
    }

    /// The commit record for `sha`, from git or the REST walk.
    public func commit(_ sha: String) -> GitCommit? {
        layer.commits[sha] ?? rest.first { $0.commit.sha == sha }?.commit
    }

    /// A commit's own change hunks, from git or the REST walk.
    public func change(_ sha: String) -> [GitFile] {
        layer.changes[sha] ?? rest.first { $0.commit.sha == sha }?.files ?? []
    }
}
