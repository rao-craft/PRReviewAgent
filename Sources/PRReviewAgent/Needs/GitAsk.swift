//  WHAT: One call to the host's `git` agent: the action and only the fields it names, never a link or a token.

import Foundation

/// What prreview asks the `git` agent, one call: the action and only the fields it names. No link and no token field:
/// prreview passes the parts its own `PullLink` read, and GitAgent holds every credential.
struct GitAsk: Encodable, Sendable, Equatable {
    var action: String
    var host: String?
    var owner: String?
    var name: String?
    var number: Int?
    var into: String?
    var branch: String?
    var what: String?
    var run: Int?
    var watch: Bool?

    init(action: String, host: String? = nil, owner: String? = nil, name: String? = nil, number: Int? = nil, into: String? = nil,
         branch: String? = nil, what: String? = nil, run: Int? = nil, watch: Bool? = nil) {
        self.action = action; self.host = host; self.owner = owner; self.name = name; self.number = number; self.into = into
        self.branch = branch; self.what = what; self.run = run; self.watch = watch
    }
}
