//  WHAT: An issue the pull request closes. In `pull.closes`, with why (`basis`) and its repository when it is another;
//        in the `opened` step, whole: its body and its page.

import Foundation

public struct PRClosed: Codable, Sendable, Equatable {
    public var number: Int
    public var title: String
    /// `open` or `closed`.
    public var state: String
    /// `owner/name`, when the issue is in another repository.
    public var repository: String?
    public var basis: CloseBasis?
    /// The issue's body.
    public var said: String?
    public var url: String?

    public init(number: Int, title: String, state: String, repository: String? = nil, basis: CloseBasis? = nil, said: String? = nil,
                url: String? = nil) {
        self.number = number; self.title = title; self.state = state; self.repository = repository; self.basis = basis
        self.said = said; self.url = url
    }
}
