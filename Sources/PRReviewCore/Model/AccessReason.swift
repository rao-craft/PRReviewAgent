//  WHAT: Why GitAgent's `history` could not read a pull request, in GitAgent's words (`access.reason`). It types a
//        refusal and is in no answer.

import Foundation

public enum AccessReason: String, Codable, Sendable, CaseIterable {
    /// gh has no login, no GH_TOKEN is kept for git, and GitHub answers anonymously that there is no such pull request.
    case signedOut = "signed-out"
    /// Every reader that tried was answered 404: a private repository, or none.
    case privateOrMissing = "private-or-missing"
    /// GitHub refused the GH_TOKEN kept for git (401), and nothing else could see the pull request.
    case tokenRefused = "token-refused"
}
