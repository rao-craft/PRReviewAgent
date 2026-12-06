//  WHAT: What the final diff did to a file.

import Foundation

public enum FileStatus: String, Codable, Sendable, CaseIterable {
    case added, modified, deleted, renamed
}
