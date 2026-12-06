//  WHAT: What N4 gave for one failed Actions run: its jobs, failed steps and the end of its log, or GitAgent's refusal,
//        which becomes gap `run-unread`.

import Foundation

public enum RunRead: Sendable, Equatable {
    case read(GitRunView)
    case refused(NeedRefusal)
}
