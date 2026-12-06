//  WHAT: The record files GitAgent's `history` listed in its manifest, opened by name. Only the paths the manifest
//        lists are opened, each checked first to lie under `<support>/github/`; a listed file that is missing or not
//        JSON is a fault.

import Foundation

public struct RecordFiles: Sendable {
    /// Each listed record's path.
    public let paths: [RecordName: String]
    /// Each listed record as the manifest describes it.
    public let listed: [RecordName: GitHistoryView.Record]

    /// The manifest's records, each path held to `<support>/github/`.
    public init(_ records: [GitHistoryView.Record], support: String) throws {
        let root = Self.standard(support + "/github") + "/"
        var paths: [RecordName: String] = [:]
        var listed: [RecordName: GitHistoryView.Record] = [:]
        for record in records {
            guard let name = RecordName(rawValue: record.name) else { continue }
            let path = Self.standard(record.path)
            guard path.hasPrefix(root) else {
                throw PRReviewFault("git's `history` lists the record `\(record.name)` at \(record.path), outside \(root): prreview reads only what git wrote into its support folder.")
            }
            paths[name] = path
            listed[name] = record
        }
        self.paths = paths
        self.listed = listed
    }

    /// The record's bytes; nil when the manifest does not list it.
    public func data(_ name: RecordName) throws -> Data? {
        guard let path = paths[name] else { return nil }
        guard let data = FileManager.default.contents(atPath: path) else {
            throw PRReviewFault("git's `history` lists the record `\(name.rawValue)` at \(path), and there is no such file.")
        }
        guard (try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])) != nil else {
            throw PRReviewFault("git's `history` lists the record `\(name.rawValue)` at \(path), and it is not JSON.")
        }
        return data
    }

    /// Every listed record is there and is JSON, before any is read.
    public func check() throws {
        for name in RecordName.allCases where paths[name] != nil { _ = try data(name) }
    }

    /// The record read as `type`; nil when the manifest does not list it.
    public func read<T: Decodable>(_ name: RecordName, as type: T.Type) throws -> T? {
        guard let data = try data(name) else { return nil }
        return try JSONRead.decode(type, from: data, file: name.file)
    }

    /// A path with `.` and `..` resolved and symlinks followed, as a file.
    static func standard(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
    }
}
