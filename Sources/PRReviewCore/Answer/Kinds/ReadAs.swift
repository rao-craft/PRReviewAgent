//  WHAT: How GitAgent's `history` read GitHub: through gh's login, a GH_TOKEN the host keeps for git, or anonymously.
//        GitAgent's words (`access.as`).

import Foundation

public enum ReadAs: String, Codable, Sendable, CaseIterable {
    case gh, token, anonymous
}
