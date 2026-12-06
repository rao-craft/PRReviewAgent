//  WHAT: A commit's checks in one word, from the latest run of each name: any red, else any pending, else all green, or
//        none at all.

import Foundation

public enum CheckState: String, Codable, Sendable, CaseIterable {
    case success, failure, pending, error, none
}
