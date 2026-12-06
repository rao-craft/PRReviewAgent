//  WHAT: Where prreview keeps what it builds, under the host's support folder: the index, each trail file, the git layer
//        per key, and a file's base history per depth beside its trail. Every write goes to a temporary file, then a
//        rename; `support/github` is GitAgent's and is never written here.

import Foundation

public struct TrailStore: Sendable {
    public let support: String

    public init(support: String) { self.support = support }

    public var trails: String { support + "/trails" }
    public var scratch: String { support + "/scratch" }
    public var github: String { support + "/github" }
    public var indexPath: String { trails + "/index.json" }

    /// `trails/<O>/<R>/<N>`.
    public func folder(repository: String, number: Int) -> String { trails + "/\(repository)/\(number)" }

    public func gitPath(repository: String, number: Int, key: String) -> String {
        folder(repository: repository, number: number) + "/git-\(key).json"
    }

    /// `<head>.<digest>.json`, relative to `trails`.
    public func trailFile(_ trail: KeptTrail) -> String { "\(trail.repository)/\(trail.number)/\(trail.head).\(trail.digest).json" }

    /// `<head>.<digest>.history/<sha256(path) prefix 12>.d<depth>.json` beside a trail file.
    public func historyPath(trailFile: String, path: String, depth: Int) -> String {
        let base = trails + "/" + String(trailFile.dropLast(".json".count))
        return base + ".history/\(Digest.sha256(path).prefix(12)).d\(depth).json"
    }

    public func index() throws -> TrailIndex {
        guard let data = FileManager.default.contents(atPath: indexPath) else { return TrailIndex() }
        return try JSONRead.decode(TrailIndex.self, from: data, file: "trails/index.json")
    }

    public func trail(file: String) throws -> KeptTrail {
        let path = trails + "/" + file
        guard let data = FileManager.default.contents(atPath: path) else {
            throw PRReviewError.call("The kept trail at \(path) is gone: call `trail` again.")
        }
        return try JSONRead.decode(KeptTrail.self, from: data, file: file)
    }

    public func git(repository: String, number: Int, key: String) -> KeptGit? {
        guard let data = FileManager.default.contents(atPath: gitPath(repository: repository, number: number, key: key)) else { return nil }
        return try? JSONDecoder().decode(KeptGit.self, from: data)
    }

    public func keep(_ layer: KeptGit, repository: String, number: Int) throws {
        try Self.write(CanonicalJSON.data(layer), to: gitPath(repository: repository, number: number, key: layer.key))
    }

    /// The trail written (unless its digest is already kept), then the index. Returns the file, relative to `trails`.
    @discardableResult
    public func keep(_ trail: KeptTrail) throws -> String {
        let file = trailFile(trail)
        let path = trails + "/" + file
        if !FileManager.default.fileExists(atPath: path) { try Self.write(CanonicalJSON.data(trail), to: path) }
        var index = try index()
        index.add(TrailIndex.Row(id: trail.id, repository: trail.repository, number: trail.number, head: trail.head,
                                 updated: trail.updated, state: trail.state, file: file))
        try Self.write(CanonicalJSON.data(index), to: indexPath)
        return file
    }

    /// `support/scratch`, emptied.
    public func emptyScratch() throws {
        try? FileManager.default.removeItem(atPath: scratch)
        try FileManager.default.createDirectory(atPath: scratch, withIntermediateDirectories: true)
    }

    /// `data` at `path` through a temporary file and a rename.
    public static func write(_ data: Data, to path: String) throws {
        let folder = (path as NSString).deletingLastPathComponent
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let temporary = folder + "/.writing-\(UUID().uuidString.prefix(8))"
        try data.write(to: URL(fileURLWithPath: temporary))
        if FileManager.default.fileExists(atPath: path) {
            _ = try FileManager.default.replaceItemAt(URL(fileURLWithPath: path), withItemAt: URL(fileURLWithPath: temporary))
        } else {
            try FileManager.default.moveItem(atPath: temporary, toPath: path)
        }
    }
}
