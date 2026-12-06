//  WHAT: GitAgent's `status` answer, narrowed to the folder's host, repository and branch.

import Foundation

public struct GitStatusView: Codable, Sendable, Equatable {
    public struct Folder: Codable, Sendable, Equatable { public var branch: String? }
    public var host: String?
    public var repository: String?
    public var folder: Folder?
}
