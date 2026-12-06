//  WHAT: The pull request as GitHub's record and git say it: its page, title, state, author, branches, when it opened
//        and how many days it ran, its size from git, the start of its body, how GitHub was read, the issues it closes,
//        how it ended, and what the login it was read as did in it.

import Foundation

public struct PRPull: Codable, Sendable, Equatable {
    public var url: String
    public var title: String
    public var state: PullState
    public var draft: Bool
    /// The author's login; absent when the account is gone.
    public var author: String?
    public var base: String
    public var branch: String
    /// `YYYY-MM-DD`.
    public var opened: String
    public var days: Int
    public var size: PRSize
    /// The current body's first 240 characters.
    public var said: String
    /// How many characters `said` left out.
    public var cut: Int?
    public var read: PRRead
    public var closes: [PRClosed]
    public var ended: PREnded?
    public var viewer: PRViewer?

    public init(url: String, title: String, state: PullState, draft: Bool, author: String?, base: String, branch: String, opened: String,
                days: Int, size: PRSize, said: String, cut: Int?, read: PRRead, closes: [PRClosed], ended: PREnded?, viewer: PRViewer?) {
        self.url = url; self.title = title; self.state = state; self.draft = draft; self.author = author; self.base = base
        self.branch = branch; self.opened = opened; self.days = days; self.size = size; self.said = said; self.cut = cut
        self.read = read; self.closes = closes; self.ended = ended; self.viewer = viewer
    }
}
